-- Story's marks, the Pokedex's groups, the trainers beaten and the clock,
-- over a small engine that keeps flags, variables, a bag and a dex.
local Kit = dofile("adv_debug/tests/kit.lua")
local t = Kit.new()
local Story, Clock, Menu = Kit.module("Story"), Kit.module("Clock"), Kit.module("Menu")

local NEW = "FLAG_SYS_NATIONAL_DEX"
local store, room, game, family = { flags = {}, vars = {} }, true, "firered", "frlg"
local session = { version = "firered", bag = {}, dex = { seen = {}, caught = {}, owned = {} } }
local Flags = {
  getFlag = function(s, _, id) return s.flags[id] == true end,
  setFlag = function(s, _, id, on) s.flags[id] = on or nil end,
  getVar = function(s, _, id) return s.vars[id] or 0 end,
  setVar = function(s, _, id, value) s.vars[id] = value end,
  badgeInfo = function(i) return { name = "BADGE" .. i } end,
}
function Flags.hasBadge(s, i) return s.flags["badge" .. i] == true end
function Flags.setBadge(s, i, on) s.flags["badge" .. i] = on or nil end
function Flags.countBadges(s)
  local n = 0
  for i = 1, 8 do if Flags.hasBadge(s, i) then n = n + 1 end end
  return n
end
function Flags.isTrainerDefeated(s, _, id) return s.flags["trainer" .. id] == true end
function Flags.setTrainerDefeated(s, _, id, on) s.flags["trainer" .. id] = on or nil end

local Dex = { NATIONAL_MAX = 6 }
function Dex.isSeen(dex, id) return dex.seen[id] == true end
function Dex.isCaught(dex, id) return dex.caught[id] == true end
function Dex.setSeen(dex, id) dex.seen[id] = true end
function Dex.setCaught(dex, id) dex.seen[id], dex.caught[id], dex.owned[id] = true, true, true end
function Dex.inRegional(id) return id <= 103 end
function Dex.enableNational(s) s.dex.national, s.dex.nationalMagic = true, 1 end

local clock = { days = 4, hours = 10, minutes = 24, seconds = 0 }
local parts = {
  Flags = Flags, Dex = Dex,
  Runtime = { getSession = function() return session end },
  Space = {
    getStore = function() return store end,
    ensureBundle = function()
      return { events = { TOWN = { objects = { { scriptKey = "a" }, { scriptKey = "b" }, { scriptKey = "a" }, {} } } },
        scripts = { a = { { op = "lock" }, { op = "trainerbattle", trainer = 7 } }, b = { { op = "msgbox" } } } }
    end,
  },
  Map = { current = "TOWN" },
  Constants = { active = function() return { require = function(_, _, name) return name end } end },
  Profile = { active = function()
    return { id = game, family = family, dex = { national = { flag = NEW, var = "VAR_NATIONAL_DEX", value = 99 } } }
  end },
  PokedexData = { isNationalUnlocked = function() return store.flags[NEW] == true end },
  Pokemon = { speciesFromNational = function(n) return 100 + n end },
  Bag = {
    has = function(bag, id) return (bag[id] or 0) > 0 end,
    set = function(bag, id, n) if n == 0 or room then bag[id] = n end return bag[id] or 0 end,
  },
  Trainers = { get = function(id) return { className = "YOUNGSTER", name = "JOEY" .. id } end,
    pack = function() return { trainers = { [7] = {}, [8] = {}, [9] = {} } } end },
  Rtc = {
    enabled = function() return family == "rse" end,
    calcLocalTime = function() return clock end,
    calcLocalTimeOffset = function(_, d, h, m, s) clock = { days = d, hours = h, minutes = m, seconds = s } end,
  },
}

local touched = 0
local menu = Menu.new({ open = function() end, close = function() end, leave = function() end, sound = function() end })
local env = Story.install(menu, parts, function() touched = touched + 1 end)
local advDay
Clock.install(menu, parts, function() touched = touched + 1 end, function() return advDay end)
menu:open()

-- Moves to the row and presses A; answers its page.
local function press(key) menu:handleInput(Kit.pad(key)) end
local function row(label)
  for i, r in ipairs(menu:top().rows) do if r.label == label then return r, i end end
  error("no row " .. label)
end
local function choose(label)
  local _, i = row(label)
  menu:top():pick(i)
  press("a")
end

t.equal(#menu:top().rows, 1, "no clock in FireRed and LeafGreen")
choose("Story")
t.equal(touched, 0, "opening a page changes nothing")

choose("Badges")
choose("Badge2 Badge")
t.check(Flags.hasBadge(store, 2) and touched == 1, "one badge, after the save's copy")
choose("All of them")
t.equal(Flags.countBadges(store), 8, "every badge")
choose("All of them")
t.equal(Flags.countBadges(store), 0, "and none")
press("b")

choose("League won")
t.check(store.flags.FLAG_SYS_GAME_CLEAR and session.game_cleared, "the League won")
choose("League won")
t.check(not store.flags.FLAG_SYS_GAME_CLEAR and not session.game_cleared, "and not won")
choose("Has the Pokedex")
t.equal(row("Has the Pokedex").value, "Yes", "the Pokedex")
choose("National Dex")
t.check(store.flags[NEW] and store.vars.VAR_NATIONAL_DEX == 99 and session.dex.national, "the National Dex, every mark")
choose("National Dex")
t.check(not store.flags[NEW] and store.vars.VAR_NATIONAL_DEX == 0 and not session.dex.national
  and not session.dex.nationalMagic, "and none of them")

choose("Event tickets")
t.equal(#menu:top().rows, 3, "two tickets and the ferry in Kanto")
choose("Mystic Ticket, Navel Rock")
t.check(session.bag.ITEM_MYSTIC_TICKET == 1 and store.flags.FLAG_ENABLE_SHIP_NAVEL_ROCK, "the item and its flag")
room = false
choose("Aurora Ticket, Birth Island")
t.check(not store.flags.FLAG_ENABLE_SHIP_BIRTH_ISLAND, "a full bag sets no flag")
t.equal(menu:top().noteColour, "red", "and says so")
choose("Mystic Ticket, Navel Rock")
t.check(session.bag.ITEM_MYSTIC_TICKET == 0 and not store.flags.FLAG_ENABLE_SHIP_NAVEL_ROCK, "both gone again")
store.vars.VAR_MAP_SCENE_ONE_ISLAND_POKEMON_CENTER_1F = 7
choose("Vermilion's ferry sails")
t.equal(store.vars.VAR_MAP_SCENE_VERMILION_CITY, 3, "the ferry sails")
t.equal(store.vars.VAR_MAP_SCENE_ONE_ISLAND_POKEMON_CENTER_1F, 7, "the story never goes back")
press("b")

local function dex() return env.dex:count(false) .. "/" .. env.dex:count(true) end
choose("Caught in the Pokedex")
choose("The region's")
t.equal(dex(), "3/3", "the region's caught are seen too")
press("b")
choose("Seen in the Pokedex")
choose("All")
t.equal(dex(), "6/3", "every one seen, the caught as they were")
session.dex.caught[106], session.dex.owned[106] = true, true
choose("The region's")
t.equal(dex(), "3/3", "only the region's seen: another caught one is not any more")
press("b")
choose("Caught in the Pokedex")
choose("None")
t.equal(dex(), "3/0", "none caught, the seen as they were")
press("b")

store.flags.trainer9 = true
choose("Trainers beaten")
t.equal(#menu:top().rows, 2, "each trainer of the map once")
choose("Youngster Joey7")
t.equal(row("Reset every trainer").value, "2 beaten", "one more beaten")
choose("Reset every trainer")
t.check(not store.flags.trainer7 and not store.flags.trainer9, "every trainer battles again")
press("b")
press("b")

game, family = "emerald", "rse"
menu:open()
t.equal(row("Clock").value, "10:24", "Hoenn's clock")
choose("Story")
choose("Event tickets")
t.equal(#menu:top().rows, 4, "four tickets in Emerald, and no ferry row")
press("b")
press("b")
choose("Clock")
t.equal(row("Shoal Cave, on entering").value, "High tide", "the tide at ten")
session.lastBerryTreeUpdate = { days = 4, hours = 9 }
choose("Hour")
press("right")
press("a")
t.equal(Clock.text(clock), "16:24", "six hours on, the minute as it was")
t.equal(clock.days, 4, "the same day")
t.equal(session.lastBerryTreeUpdate.hours, 16, "berries count from there")
t.equal(row("Shoal Cave, on entering").value, "Low tide", "the tide at four")
t.equal(row("Eevee, by friendship").value, "Espeon", "Espeon after noon")
advDay = { length = function() return 72 end, isNight = function() return true end }
menu:top():refresh()
t.equal(row("Eevee, by friendship").value, "Umbreon, by Advance Day", "Advance Day's hour decides")
advDay.length = function() return "real" end
menu:top():refresh()
t.equal(row("Eevee, by friendship").value, "Espeon", "but on REAL")
for hour, want in pairs({ [0] = true, [2] = true, [3] = false, [8] = false, [9] = true, [14] = true, [15] = false,
  [20] = false, [21] = true }) do
  t.equal(Clock.highTide(hour), want, "the tide at " .. hour)
end
t.finish()
