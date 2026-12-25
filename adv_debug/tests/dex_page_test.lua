-- A mod's page (src/ModPage.lua) and Advance Dex's tests (src/DexPage.lua),
-- over stand-ins for the engine and the mod.
local Kit = dofile("adv_debug/tests/kit.lua")
local t = Kit.new()
local Menu, ModPage, DexPage = Kit.module("Menu"), Kit.module("ModPage"), Kit.module("DexPage")
local DexMods = Kit.module("DexMods")

local touched, log = 0, {}
local menu = Menu.new({ open = function() end, close = function() end, sound = function() end,
  leave = function() log[#log + 1] = "leave" end })
local function press(key) menu:handleInput(Kit.pad(key)) end
local function rowOf(label)
  for i, row in ipairs(menu:top().rows) do if row.label == label then return row, i end end
end
local function choose(label)
  local _, index = rowOf(label)
  if not t.check(index, "a row " .. label) then return end
  menu:top():pick(index)
  press("a")
end

-- The mods, the wild and the Pokedex parts as one.
local values = { wild = "region", dexnavChain = "on" }
local chain, models, called = {}, { dark = false }, nil
local exports = {
  Settings = { ROWS = {
    { key = "wild", label = "WILD", place = 1,
      values = { { "game", "GAME" }, { "region", "REGION" }, { "national", "NATIONAL" } } },
    { key = "dexnavChain", label = "DEXNAV CHAIN", place = 7, values = { { "off", "OFF" }, { "on", "ON" } } },
  } },
  options = function() return { wild = values.wild, dexnavChain = values.dexnavChain } end,
  option = function(key) return values[key] end,
  setOption = function(key, value) values[key] = value end,
  legends = function() return { { name = "HO_OH", map = "PEAK", x = 4, y = 7 } } end,
  tests = {
    wild = {},
    legendMap = function(spot) return "EM_" .. spot.map end,
    callLegend = function(name) called = name; return { map = "PEAK", x = 4, y = 7 } end,
    forgetLegends = function() log[#log + 1] = "forget" end,
    species = function() return { 25 } end,
    chain = function(species) return chain[species] or 0 end,
    setChain = function(species, n) chain[species] = n end,
    models = { { style = "dark", name = "DARK CASE" } },
    hasModel = function(style) return models[style] end,
    setModel = function(style, on) models[style] = on end,
  },
}

local odds, force = "512", {}
local shiny = {
  Settings = { ROWS = { { key = "shinyOdds", label = "SHINY ODDS", place = 4,
    values = { { "game", "GAME" }, { "512", "1/512" } } } } },
  option = function() return odds end,
  setOption = function(_, value) odds = value end,
  tests = { shiny = force },
}
local evos = { Settings = { ROWS = {} }, tests = { evoItems = { 10, 11, 12 } } }

-- The engine.  Hoenn's order here: 252 to 254 first.
local Dex = { NATIONAL_MAX = 386 }
function Dex.regionalNumber(species) return species >= 252 and species <= 254 and species - 251 or nil end
function Dex.setCaught(dex, species) dex.seen[species], dex.caught[species] = true, true end
function Dex.countCaught(dex) local n = 0 for _ in pairs(dex.caught) do n = n + 1 end return n end
local session = { dex = { seen = { [7] = true }, caught = { [7] = true } }, bag = { [10] = 1 } }
local flags, room = {}, 2
local parts = {
  Bag = { has = function(bag, id) return bag[id] ~= nil end,
    add = function(bag, id)
      if room == 0 then return false end
      bag[id], room = 1, room - 1
      return true
    end },
  Dex = Dex, Pokemon = { name = function() return "PIKACHU" end },
  Profile = { active = function() return { id = "emerald" } end },
  Flags = { active = function() return { IDS = setmetatable({}, { __index = function(_, name) return name end }) } end,
    setFlag = function(_, _, flag, on) flags[flag] = on end },
  Runtime = { getSession = function() return session end },
  Space = { getStore = function() return {} end },
}
local function region(game) return { game = game, flag = function(name) return game .. " " .. name end } end
local world = { regions = { list = function() return { region("emerald"), region("firered") } end },
  touch = function() touched = touched + 1 end, maps = function() return {} end,
  nameOf = function() return "HIGH PEAK" end,
  warp = function(...) log[#log + 1] = table.concat({ ... }, " ") end }

-- No mod, no row.
local installed = {}
ModPage.install(menu, function(id) return installed[id] and { exports = installed[id] } end, world.touch,
  DexPage.new(menu, parts, world))
menu:open()
t.equal(#menu:top().rows, 0, "no row without the mod")
installed.adv_shiny = shiny
menu:open()
choose("Advance Dex")
t.equal(#menu:top().rows, 1, "Advance Shiny alone: its option")
press("select")
t.equal(#menu:top().rows, 2, "its test, and the count of those caught")
press("select")
press("b")
installed.adv_pokedex, installed.adv_evos = exports, evos
menu:open()
choose("Advance Dex")

-- The options.
local _, place = rowOf("SHINY ODDS")
t.equal(place, 2, "each mod's option in the page's order")
t.equal(rowOf("WILD").value, "REGION", "an option shows its value")
choose("DEXNAV CHAIN")
t.equal(values.dexnavChain, "off", "one with two values changes in place")
choose("WILD")
t.equal(menu:top().index, 2, "one with more opens them, on the one it has")
press("down")
press("a")
t.equal(values.wild, "national", "A sets it")
t.equal(menu:top().title, "Advance Dex", "and goes back")
t.equal(rowOf("WILD").value, "NATIONAL", "where it shows")
t.equal(touched, 2, "both copied the save first")

-- The tests.
press("select")
choose("Guests on every encounter")
choose("Next wild one shiny")
t.check(exports.tests.wild.guests and force.shiny, "both on")
choose("Guests on every encounter")
t.equal(exports.tests.wild.guests, nil, "and off")
t.equal(touched, 2, "neither is in the save")
choose("DexNav's chain")
t.equal(menu:top().title, "Advance Dex", "no chain with the option off")
values.dexnavChain = "on"
menu:top():refresh()
choose("DexNav's chain")
choose("PIKACHU")
press("right")
press("a")
t.equal(chain[25], 10, "the chain's number")
t.equal(rowOf("PIKACHU").value, 10, "shown")
press("b")
choose("Pokedex models")
choose("DARK CASE")
t.equal(models.dark, true, "a model given")
choose("DARK CASE")
t.equal(models.dark, false, "and taken away")
press("b")

-- The Pokedex.
DexPage.catchUpTo(Dex, session.dex, 4)
t.check(session.dex.caught[252] and session.dex.caught[254] and session.dex.caught[1], "the region's first, then 1")
t.check(not session.dex.caught[7] and session.dex.seen[7], "the others only seen")
t.equal(session.dex.owned, session.dex.caught, "owned and caught are one table")
menu:top():refresh()
t.equal(rowOf("Caught, from the first").value, 4, "counted")

-- The items: two fit, then none.
choose("Evolution items")
t.equal(rowOf("Evolution items").value, "3 of 3", "one of each that was missing")
session.bag[11], room = nil, 0
menu:top():refresh()
choose("Evolution items")
t.equal(menu:top().note, "The bag is full", "a full bag says so")

-- The legendaries.
choose("Bring every legendary back")
t.equal(log[#log], "forget", "the mod's own")
t.equal(flags["emerald FLAG_CAUGHT_LUGIA"], false, "and the islands'")
t.equal(flags["firered FLAG_FOUGHT_LUGIA"], false, "of each region")
choose("Go to a legendary")
t.equal(rowOf("Ho-Oh").value, "High Peak", "where it is")
choose("Ho-Oh")
t.equal(called, "HO_OH", "it is called")
t.equal(log[#log - 1] .. "/" .. log[#log], "leave/EM_PEAK 4 8 up", "and the player goes to stand in front")

-- A version of the mod from before its tests.
t.equal(#DexPage.rows({}, {}), 0, "no tests, an empty tab")
DexMods.exports(function() return { exports = shiny } end).setOption("shinyOdds", "game")
t.equal(odds, "game", "an option goes to the mod that has it")
t.finish()
