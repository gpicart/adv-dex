-- WILD's guests: the slots built from a line, the region's tables, and the
-- roll with the engine's modules stood in for: run from the repository's
-- root with luajit adv_wild/tests/guests_test.lua.
package.path = "./?.lua;" .. package.path
local Guests = require("adv_wild.src.Guests")
local Wild = require("adv_wild.src.Wild")
local Hoenn = require("adv_wild.src.guests.Hoenn")
local Kanto = require("adv_wild.src.guests.Kanto")
local NationalKanto = require("adv_wild.src.national.Kanto")
local NationalHoenn = require("adv_wild.src.national.Hoenn")
local AREAS = require("shared.Areas")
local t = require("shared.tests.kit").new()
local check = t.check

local AREA = {}
for _, area in ipairs(AREAS) do AREA[area.key] = area end

local function rows(line)
  local out = Guests.parse(line)
  for _, row in ipairs(out) do row.species = row.name end
  return out
end
local function odds(area, slots)
  local out = {}
  for i, slot in pairs(slots) do out[slot.species] = (out[slot.species] or 0) + AREA[area].odds[i] end
  return out
end

local alone = Guests.slots(AREA.land, rows("SEVIPER 19 15-17"), {})
check(#alone == 12 and odds("land", alone).SEVIPER == 100, "a guest alone takes every slot")
check(alone[1].minLevel == 15 and alone[1].maxLevel == 17, "at its levels")
local two = odds("land", Guests.slots(AREA.land, rows("LOTAD 30 1-2, SEEDOT 30 1-2, SURSKIT 1 3-3"), {}))
check(math.abs(two.LOTAD - two.SEEDOT) <= 2 and two.SURSKIT >= 1 and two.SURSKIT <= 4, "shares follow the line")
local mixed = Guests.slots(AREA.land, rows("ODDISH 35 22-26"), rows("BULBASAUR 10 24-26"))
check(odds("land", mixed).BULBASAUR == 10 and odds("land", mixed).ODDISH == 90, "a choice is one 10% slot")
local only = Guests.slots(AREA.super, {}, rows("OMANYTE 15 25-30"))
check(only[3].species == "OMANYTE" and only[1] == nil and only[5] == nil, "a choice alone leaves the rest to the game")
check(Guests.slots(AREA.land, {}, {}) == nil, "nobody to place")
local both = rows("ONIX 40 36-40, DITTO 20 36-40, PUPITAR 20 36-40")
local full = Guests.slots(AREA.land, both, {})
both[1].away = true
local left = Guests.slots(AREA.land, both, {})
for i, slot in pairs(full) do
  local now = left[i] and left[i].species
  check(now == (slot.species ~= "ONIX" and slot.species or nil), "one that is away leaves its slots to the game: " .. i)
end
check(Guests.slots(AREA.land, { both[1] }, {}) == nil, "only one that is away: nobody")

-- Every line of the two tables reads whole, and fits its area.
local function checkMaps(label, maps)
  for name, lines in pairs(maps) do
    for key, line in pairs(lines) do
      local parsed, back = Guests.parse(line), {}
      for _, r in ipairs(parsed) do back[#back + 1] = ("%s %d %d-%d"):format(r.name, r.share, r.min, r.max) end
      if table.concat(back, ", ") ~= line or not AREA[key] then check(false, label .. " " .. name .. " " .. key) end
      for _, r in ipairs(parsed) do
        if r.min > r.max or r.min < 2 or r.max > 70 or r.share < 1 then check(false, name .. ": " .. r.name) end
      end
    end
  end
  check(next(maps) ~= nil, label .. " read")
end
checkMaps("Hoenn", Hoenn.MAPS)
checkMaps("Ruby and Sapphire's Safari Zone", Hoenn.EXTRA.MAPS)
checkMaps("Hoenn's choices", Hoenn.CHOICES)
checkMaps("NATIONAL's Hoenn", NationalHoenn.MAPS)
checkMaps("NATIONAL's choices in Hoenn", NationalHoenn.CHOICES)
checkMaps("NATIONAL's Kanto", NationalKanto.MAPS)
checkMaps("NATIONAL's choices in Kanto", NationalKanto.CHOICES)
checkMaps("Kanto", Kanto.MAPS)
checkMaps("Kanto's choices", Kanto.CHOICES)

-- The roll: a FireRed with one map, where every roll reads the first slot.
local function land(species)
  local slots = {}
  for i = 1, 12 do slots[i] = { species = species, minLevel = 5, maxLevel = 5 } end
  return { rate = 21, slots = slots }
end
local route = { mapGroup = 3, mapNum = 23, land = land("ODDISH") }
local town = { mapGroup = 3, mapNum = 99, land = land("RATTATA") }
local roll, wild, force = 0, "region", {}
local function read(id)
  local header = ({ r5 = route, town = town })[id]
  return header.land.slots[1].species, header.land.rate
end
local Encounters = {
  _tables = { ROUTE5 = route, TOWN = town },
  ensureLoaded = function() end,
  tableFor = function(id) return ({ r5 = route, town = town })[id] end,
  onStep = read, rollSweetScent = read, rollRocks = function() error("broken roll") end, rollFishing = read,
}
local function all() return true end
local regions = { { id = "kanto", game = "firered", owns = all } }
local seen
local Bridge = { startWild = function(_, _, _, extra) seen = route.land.slots[1].species; return extra end }
local atlas = Wild.install({ Guests = Guests, ["shared.Areas"] = AREAS,
  ["guests.Kanto"] = Kanto, ["guests.Hoenn"] = Hoenn,
  ["national.Kanto"] = { MAPS = { ROUTE5 = { land = "PIDGEOTTO 900 13-15" } } } }, {
  Bridge = Bridge, Encounters = Encounters, Map = { current = "r5" },
  Pokemon = { speciesFromName = function(name) return name end },
  Profile = { active = function() return { id = "firered" } end },
  Rng = { Random = function() return roll end },
  regions = {
    list = function() return regions end,
    across = function(id, name) return #regions > 1 and id == "hoenn" and name == "ONIX" end,
  },
}, function() return wild end, force)

local own = route.land.slots
local species, rate = Encounters.onStep("r5")
check(species == "BELLSPROUT" and rate == 21, "FireRed's Route 5 lends LeafGreen's BELLSPROUT, at the map's own rate")
check(route.land.slots == own, "the game's table is back after the roll")
for _, slot in ipairs(atlas.maps()["3:23"].land) do
  if slot.species == "ODDISH" then check(false, "a species the map already has is no guest") end
end
roll = 1
check(Encounters.onStep("r5") == "ODDISH", "the other three encounters are the game's")
force.guests = true
check(Encounters.onStep("r5") == "BELLSPROUT", "every one is a guest when a test asks")
force.guests = nil
roll = 0
check(Encounters.onStep("town") == "RATTATA", "a map without guests")
check(not pcall(Encounters.rollRocks, "r5") and route.land.slots == own, "a roll that fails leaves the table as it was")

-- A battle: the guests are in the table while a guest's starts.
local guest = atlas.maps()["3:23"].land[1]
check(Bridge.startWild(nil, nil, { species = "BELLSPROUT", level = guest.minLevel }, "opts") == "opts"
  and seen == "BELLSPROUT" and route.land.slots == own, "a guest's battle sees the guests, and the game's are back")
Bridge.startWild(nil, nil, { species = "ODDISH", level = 5 })
check(seen == "ODDISH", "the map's own sees its own")
Bridge.startWild(nil, nil, { species = "BELLSPROUT", level = 99 })
check(seen == "ODDISH", "and so does one that is not from here")
wild = "national"
check(Encounters.onStep("r5") == "PIDGEOTTO", "NATIONAL: its own guests beside the region's")
wild = "game"
check(Encounters.onStep("r5") == "ODDISH", "GAME: no guests")

-- Kanto inside Emerald: two maps with the same number, each with its own region's guests.
local hoennRoad = { mapGroup = 3, mapNum = 23, land = land("GOLBAT") }
local hoennCave = { mapGroup = 24, mapNum = 7, land = land("ZUBAT") }
local here = { r5 = route, road = hoennRoad, cave = hoennCave }
Encounters._tables = { FR_ROUTE5 = route, EM_ROUTE114 = hoennRoad, EM_RUSTURF_TUNNEL = hoennCave }
Encounters.tableFor = function(id) return here[id] end
local function kantos(id) return id:find("^FR_") ~= nil end
regions = {
  { id = "hoenn", game = "emerald", owns = function(id) return not kantos(id) end },
  { id = "kanto", game = "firered", owns = kantos },
}
local joined = Wild.install({ Guests = Guests, ["shared.Areas"] = AREAS,
  ["guests.Kanto"] = Kanto, ["guests.Hoenn"] = Hoenn, ["national.Kanto"] = { MAPS = {} },
  ["national.Hoenn"] = { MAPS = { RUSTURF_TUNNEL = { land = "ONIX 50 5-8, DUNSPARCE 50 5-8" } } } }, {
  Bridge = Bridge, Encounters = Encounters, Map = { current = "r5" },
  Pokemon = { speciesFromName = function(name) return name end },
  Profile = { active = function() return { id = "emerald" } end },
  Rng = { Random = function() return 0 end },
  regions = {
    list = function() return regions end,
    across = function(id, name) return id == "hoenn" and name == "ONIX" end,
  },
}, function() return wild end)
wild = "national"
local function has(header, name)
  for _, slot in ipairs(joined.of(header).land) do if slot.species == name then return true end end
  return false
end
check(has(route, "BELLSPROUT") and not has(route, "ZANGOOSE"), "Kanto's Route 5 has Kanto's")
check(has(hoennRoad, "ZANGOOSE") and not has(hoennRoad, "BELLSPROUT"), "Hoenn's map of the same number, Hoenn's")
check(joined.maps()["3:23"] == joined.of(hoennRoad) and joined.maps()["kanto:3:23"] == joined.of(route),
  "Emerald's go by their number, as ever")
check(has(hoennCave, "DUNSPARCE") and has(hoennCave, "ZUBAT") and not has(hoennCave, "ONIX"),
  "NATIONAL: one that lives in the other region is left to it")
check(joined.mapsWith("BELLSPROUT")[1] == "FR_ROUTE5" and #joined.mapsWith("GOLBAT") == 0,
  "the maps where one is a guest")

t.finish()
