-- The lists to pick from (src/Catalog.lua) and the bag's page.
local Kit = dofile("adv_debug/tests/kit.lua")
local t = Kit.new()
local Catalog, Items, Menu = Kit.module("Catalog"), Kit.module("Items"), Kit.module("Menu")

local ITEMS = {
  [0] = { name = "????????", pocket = "ITEMS" },
  [13] = { name = "POTION", pocket = "ITEMS" }, [52] = { name = "????????", pocket = "ITEMS" },
  [121] = { name = "ORANGE MAIL", pocket = "ITEMS" }, [200] = { name = "LEFTOVERS", pocket = "ITEMS", holdEffect = 40 },
  [259] = { name = "MACH BIKE", pocket = "KEY_ITEMS" },
  [289] = { name = "TM01", pocket = "TM_CASE" }, [339] = { name = "HM01", pocket = "TM_CASE" },
}
local ItemsData = {
  ensureLoaded = function() return ITEMS end, info = function(id) return ITEMS[id] end,
  isHm = function(id) return id == 339 end, slotMax = function() return 99 end,
  displayName = function(id) return ITEMS[id].name end,
}
local Pokemon = {
  moveFromTmItem = function(id) return id end, moveName = function(id) return id == 289 and "FOCUS PUNCH" or "CUT" end,
}
local catalog = Catalog.new({ ItemsData = ItemsData, Pokemon = Pokemon,
  Mail = { isMailItem = function(id) return id == 121 end } })
local function labels(rows)
  local out = {}
  for i, row in ipairs(rows) do out[i] = row.label end
  return table.concat(out, ",")
end
t.equal(labels(catalog:pocketItems("ITEMS")), "Leftovers,Orange Mail,Potion", "a pocket by name, no unused slots")
t.equal(labels(catalog:pocketItems("TM_CASE")), "TM01 Focus Punch,HM01 Cut", "the machines with their move")
t.equal(labels(catalog:holdable(true)), "Leftovers", "held items with an effect")
t.equal(labels(catalog:holdable(false)), "Leftovers,Potion,TM01 Focus Punch", "no key item, HM or Mail is held")

-- A bag with room for two kinds.
local bag = { pockets = { ITEMS = {} }, counts = {} }
local Bag = { Coins = { MAX_COINS = 9999, get = function(s) return s.coins end, set = function(s, v) s.coins = v end } }
function Bag.get(b, id) return b.counts[id] or 0 end
function Bag.has(b, id) return Bag.get(b, id) > 0 end
function Bag.set(b, id, count)
  local used = 0
  for other, n in pairs(b.counts) do if other ~= id and n > 0 then used = used + 1 end end
  if count == 0 or used < 2 then b.counts[id] = count end
  return Bag.get(b, id)
end
function Bag.add(b, id, count) return Bag.set(b, id, count) == count end

local session, touched = { bag = bag, money = 3000, coins = 0 }, 0
local menu = Menu.new({ open = function() end, close = function() end, leave = function() end, sound = function() end,
  touch = function() touched = touched + 1 end, tabKey = function() return "L/R" end })
local Runtime = { getSession = function() return session end }
Items.install(menu, { Bag = Bag, ItemsData = ItemsData, Runtime = Runtime }, catalog)
menu:open()
local function press(...) for _, key in ipairs({ ... }) do menu:handleInput(Kit.pad(key)) end end
t.equal(menu:top().rows[2].value, "3000", "the money now")
press("a", "a", "up", "a")
t.equal(bag.counts[200], 2, "the count set on the number page")
t.equal(menu:top().rows[1].value, "2", "is on the list")
press("select", "select", "a")
t.equal(menu:top().note, "1 given", "the machines go in while there is room")
press("up", "a")
t.equal(menu:top().note:sub(1, 6), "Cannot", "a full pocket says so")
press("b", "down", "a", "up", "a")
t.equal(session.money, 4000, "money by the thousand")
t.check(touched >= 4, "each change copies the save first")
t.finish()
