-- The DexNav on SELECT (src/nav/Select.lua) and its row in the START menu:
-- run from the repository's root with luajit adv_dex/tests/select_test.lua.
package.path = "./?.lua;" .. package.path
local DexNav = require("adv_dex.src.nav.DexNav")
local Select = require("adv_dex.src.nav.Select")
local Kit = require("adv_dex.tests.kit")
local t = Kit.new()
local check = t.check

local session, on, opened, native, pressed = {}, true, 0, 0, true
local where = {}
local function is(key) return function() return where[key] == true end end
local parts = {
  Field = {}, Player = {}, Map = {},
  Runtime = { getSession = function() return session end, uiBusy = is("busy") },
  UnionRoom = { isUnionMap = is("union") },
  Link = { link = {}, inLinkRoom = is("link") },
  Pike = { inBattlePike = is("pike") },
  Pyramid = { inPyramid = is("pyramid") },
  Game3 = { _handleRegisteredItem = function() native = native + 1 end },
}
local bucket = Kit.bucket()
local select = Select.install(parts, bucket, function() return on end, function(held)
  opened = opened + (held and 1 or 0)
end)
local game = { session = session, input = { wasPressed = function() return pressed end } }
-- What a frame on the map does: "dexnav", "game" or nothing.
local function frame()
  local before, nativeBefore = opened, native
  parts.Game3._handleRegisteredItem(game)
  return opened > before and "dexnav" or native > nativeBefore and "game" or nil
end

check(frame() == "game" and not select.get(), "unassigned: SELECT is the game's")
session.registeredItem = 259
select.toggle()
check(select.get() and session.registeredItem == nil and frame() == "dexnav", "assigned: the item leaves the button")
pressed = false
check(frame() == nil, "not without the button")
pressed = true
for _, key in ipairs({ "busy", "union", "link", "pike", "pyramid" }) do
  where[key] = true
  check(frame() == nil, key .. ": nothing opens")
  where[key] = nil
end
parts.Field.locked = true
check(frame() == nil, "nor in a scene")
parts.Field.locked = nil
session.registeredItem = 0
check(frame() == "dexnav", "Ruby and Sapphire's 0 is no item")
session.registeredItem = 259
check(frame() == "game" and not select.get(), "an item registered later has the button")
select.toggle()
check(select.get() and session.registeredItem == nil, "and the DexNav takes it back")
on = false
check(frame() == "game", "DEXNAV on OFF: the game's")
on = true
select.toggle()
check(not select.get() and bucket.data.select == nil and frame() == "game", "taken off")

local function rows(...)
  local items = {}
  for i, id in ipairs({ ... }) do items[i] = { id = id } end
  return DexNav.withRow(items, function() end)
end
check(rows("pokedex", "party")[2].id == "dexnav", "START has the row after the Pokedex")
check(#rows("party") == 1, "none before the Pokedex")
check(#rows("pokedex", "party", "pokenav") == 3, "none with the PokeNav")

t.finish()
