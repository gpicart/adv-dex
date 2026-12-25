-- TIME OF DAY: the species' halves, what each hour does with the slots, and
-- the tables a roll gets, with the engine's modules stood in for: run from
-- the repository's root with luajit adv_wild/tests/hours_test.lua.
package.path = "./?.lua;" .. package.path
local Guests = require("adv_wild.src.Guests")
local Hours = require("adv_wild.src.Hours")
local HourTables = require("adv_wild.src.HourTables")
local Wild = require("adv_wild.src.Wild")
local AREAS = require("shared.Areas")
local t = require("shared.tests.kit").new()
local check = t.check

local function same(name) return name end
local sides = Hours.sides(same)
local night, day = 0, 0
for name in (Hours.NIGHT .. " " .. Hours.DAY):gmatch("%S+") do
  if sides[name] == "night" then night = night + 1 else day = day + 1 end
end
local all = 0
for _ in pairs(sides) do all = all + 1 end
check(all == night + day, "no species twice in the lists")
check(sides.HOOTHOOT == "night" and sides.PIDGEY == "day" and sides.ZIGZAGOON == nil, "night, day and any hour")

local function slot(species) return { species = species, minLevel = 2, maxLevel = 3 } end
local function near(a, b) return math.abs(a - b) < 1e-9 end
local function plan(rows, hour) return Hours.plan(rows, sides, hour) end
local even = { { slot = slot("PIDGEY"), weight = 50 }, { slot = slot("RATTATA"), weight = 50 } }
check(plan(even, "night").chance == 0.5, "half of the other's encounters change hands")
local rare = { { slot = slot("PIDGEY"), weight = 90 }, { slot = slot("RATTATA"), weight = 10 } }
check(near(plan(rare, "night").chance * 90 + 10, 30), "a rare one goes up to three times, no more")
check(plan(rare, "day").chance == 0.5, "and is halved at the other hour")
check(plan({ even[1] }, "night") == nil and plan({ even[1] }, "day") == nil, "one half alone: no change")
local takers = plan({
  even[1], { slot = slot("RATTATA"), weight = 30 }, { slot = slot("ODDISH"), weight = 10 },
}, "night")
check(Hours.taker(takers, 0).species == "RATTATA" and Hours.taker(takers, 0.74).species == "RATTATA"
  and Hours.taker(takers, 0.76).species == "ODDISH" and Hours.taker(takers, 1).species == "ODDISH", "by their shares")

-- One route with grass and rods, one indoors.
local function header(num)
  local land, fishing = {}, {}
  for i = 1, 12 do land[i] = slot(i <= 6 and "PIDGEY" or i == 7 and "ZIGZAGOON" or "RATTATA") end
  for i = 1, 10 do fishing[i] = slot(i == 6 and "GOLDEEN" or i == 7 and "STARYU" or "MAGIKARP") end
  return { mapGroup = 1, mapNum = num, land = { rate = 20, slots = land }, fishing = { rate = 20, slots = fishing } }
end
local route, house = header(1), header(2)
local now, random = "night", 0
local env = {
  hour = function() return now end, sides = function() return sides end,
  outdoors = function(id) return id == "route" end, random = function() return random end,
}
local m = { ["shared.Areas"] = AREAS, Hours = Hours, Wild = Wild }
local tables = HourTables.new(m, env)
local fields = tables.fields("route", route, nil, nil)
check(fields.land[1].species == "RATTATA" and fields.land[7].species == "ZIGZAGOON", "at night the grass is Rattata's")
check(#fields.land == 12 and fields.land[1].minLevel == 2, "the list whole, at that Pokemon's levels")
check(fields.fishing[6].species == "STARYU" and fields.fishing[1].species == "MAGIKARP", "each rod by itself")
check(route.land.slots[1].species == "PIDGEY", "the game's table is not touched")
now = "day"
check(tables.fields("route", route).land[12].species == "PIDGEY", "by day it is Pidgey's")
random = 4095
check(tables.fields("route", route) == nil, "the other half of the encounters are as always")
random, now = 0, nil
check(tables.fields("route", route) == nil, "OFF or no clock")
now = "night"
check(tables.fields("house", house) == nil, "not indoors")
check(tables.fields("route", nil) == nil, "nor without a table")
local guests = { land = {} }
for i = 1, 12 do guests.land[i] = slot("HOOTHOOT") end
local current = tables.fields("route", route, guests, guests)
check(current.land[1].species == "HOOTHOOT", "a guests' roll keeps the guests of the hour")

-- The marks for the DexNav and the Pokedex.
local function ways()
  return { { species = "PIDGEY", share = 80 }, { species = "RATTATA", share = 15 },
    { species = "ZIGZAGOON", share = 5 } }
end
local list = ways()
tables.mark("route", "land", list)
check(list[1].side == "day" and list[2].side == "night" and list[3].side == nil, "a side each, none for any hour")
check(near(list[1].night, 50) and near(list[2].night, 45) and near(list[3].night, 5), "the shares at night")
check(near(list[1].day, 87.5) and near(list[2].day, 7.5) and near(list[3].day, 5), "and by day")
check(list[1].share == 80, "the share stays the whole day's")
list = ways()
tables.marker("route", true)("land", list)
check(near(list[2].share, 45), "for the DexNav, this hour's")
local function unmarked(id, key)
  list = ways()
  tables.marker(id, true)(key, list)
  return list[1].side == nil and list[1].night == nil and list[1].share == 80
end
check(unmarked("house", "land") and unmarked("route", "rocks"), "no marks indoors nor at the rocks")
now = nil
check(unmarked("route", "land"), "nor with it OFF or no clock")
now = "night"
list = { { species = "PIDGEY", share = 100 } }
tables.mark("route", "land", list)
check(list[1].side == nil, "nor where the hour changes nothing")

-- Through the roll, over a whole table: shares, and the table back.
local function lcg() random = (random * 1103515245 + 12345) % 2147483648; return math.floor(random / 65536) end
env.random = function(n) return lcg() % n end
local odds = AREAS[1].odds
local function read(id)
  local slots, at = ({ route = route, house = house })[id].land.slots, lcg() % 100
  for i = 1, 12 do
    at = at - odds[i]
    if at < 0 then return slots[i].species end
  end
end
local Encounters = {
  _tables = {}, ensureLoaded = function() end,
  onStep = read, rollSweetScent = read, rollRocks = read, rollFishing = read,
  tableFor = function(id) return ({ route = route, house = house })[id] end,
}
Wild.install({ Guests = Guests, ["shared.Areas"] = AREAS }, {
  Bridge = {}, Encounters = Encounters, Map = {}, Pokemon = {}, Profile = {}, Rng = { Random = lcg },
}, function() return "game" end, nil, tables)
local own, count = route.land.slots, {}
for _ = 1, 20000 do
  local species = Encounters.onStep("route")
  count[species] = (count[species] or 0) + 1 / 200
end
check(math.abs(count.PIDGEY - 50) < 2 and math.abs(count.RATTATA - 45) < 2 and math.abs(count.ZIGZAGOON - 5) < 1,
  ("80/5/15 is 50/5/45 at night: %.0f/%.0f/%.0f"):format(count.PIDGEY, count.ZIGZAGOON, count.RATTATA))
check(route.land.slots == own, "the game's table is back")
t.finish()
