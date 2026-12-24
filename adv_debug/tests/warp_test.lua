-- The warp: how the maps are grouped and named, and where one lands.
local Kit = dofile("adv_debug/tests/kit.lua")
local t = Kit.new()
local Names, Places = Kit.module("Names"), Kit.module("Places")
local Landing, World = Kit.module("Landing"), Kit.module("World")

t.equal(Names.title("POK\195\169MON TOWER"), "Pok\195\169mon Tower", "a name in capitals")
t.equal(Names.title("MT. PYRE"), "Mt. Pyre", "with a stop")
t.equal(Names.title("HP UP"), "HP Up", "HP stays in capitals")
t.equal(Places.label("EM_ROUTE104_PRETTY_PETAL_FLOWER_SHOP", "ROUTE 104"), "Pretty Petal Flower Shop",
  "a map without its place's name")
t.equal(Places.label("EM_ROUTE104", "ROUTE 104"), "Route 104", "the place's own map")
t.equal(Places.label("EM_GRANITE_CAVE_B1F", "GRANITE CAVE"), "B1F", "a floor stays in capitals")
t.equal(Places.label("SEVII_ONE_ISLAND_HOUSE1", "ONE ISLAND"), "House 1", "a number apart")
t.equal(Places.label("EM_TRADE_CENTER", ""), "Trade Center", "a map with no place")

local maps = {
  EM_OLDALE_TOWN = { regionMapSectionId = 1, mapType = 1 },
  EM_OLDALE_TOWN_MART = { regionMapSectionId = 1, mapType = 8 },
  EM_OLDALE_TOWN_HOUSE = { regionMapSectionId = 1, mapType = 8 },
  EM_ROUTE124 = { regionMapSectionId = 39, mapType = 6 },
  EM_GRANITE_CAVE_1F = { regionMapSectionId = 80, mapType = 4 },
  RU_BATTLE_TOWER_BATTLE_ROOM = { regionMapSectionId = 80, mapType = 8 },
  EM_PROTOTYPE_X = { regionMapSectionId = 80, mapType = 4 },
}
local names = { [1] = "OLDALE TOWN", [39] = "ROUTE 124", [80] = "GRANITE CAVE" }
local tabs = Places.group(maps, "rse", function(_, section) return names[section] end)
t.equal(#tabs.towns, 1, "one town")
t.equal(tabs.towns[1].maps[1].id, "EM_OLDALE_TOWN", "its own map first")
t.equal(tabs.towns[1].maps[2].label, "House", "then by name")
t.equal(tabs.routes[1].name, "Route 124", "a sea route is a route")
t.equal(#tabs.places[1].maps, 1, "the prototypes and the rooms that stop the game are left out")
tabs = Places.group({ SEVII_ONE_ISLAND = { regionMapSectionId = 143, mapType = 1 } }, "frlg",
  function() return "ONE ISLAND" end)
t.equal(#tabs.sevii, 1, "the Sevii Islands have a tab")

-- "#" wall, "." land, "~" water, "x" taken land.
local function ground(rows)
  local function at(x, y) return rows[y + 1]:sub(x + 1, x + 1) end
  return { width = #rows[1], height = #rows,
    land = function(x, y) return at(x, y) == "." or at(x, y) == "x" end,
    water = function(x, y) return at(x, y) == "~" end,
    taken = function(x, y) return at(x, y) == "x" end }
end
local function lands(rows, fly, doors)
  local x, y = Landing.find(ground(rows), fly, doors or {})
  return x and x .. "," .. y or "nowhere"
end
local town = { "#####", "##..#", "#...#", "#####" }
t.equal(lands(town, { x = 3, y = 1 }, { { x = 1, y = 1 } }), "3,1", "where Fly lands")
t.equal(lands(town, { x = 0, y = 0 }, { { x = 1, y = 1 } }), "1,2", "not in a wall: below the door instead")
t.equal(lands({ "###", "#.#", "#x#", "#x#" }, nil, { { x = 1, y = 3 } }), "1,1", "past taken cells")
t.equal(lands({ "#.#", "#.#", "#.#", "#.#" }, nil, { { x = 1, y = 0 }, { x = 1, y = 3 } }), "1,3",
  "of two doors, the lowest")
t.equal(lands({ "...", "###", "#x#" }, nil, { { x = 1, y = 2 } }), "1,2", "a door with walls all round: on it")
t.equal(lands({ ".#...", "##...", ".#..." }), "2,1", "no door: the widest ground, near the middle")
t.equal(lands({ "~~~", "~~~", "~~~" }), "1,1", "all water: on the water")
t.equal(lands({ "~~~", "~.~", "~~~" }, nil, { { x = 0, y = 0 } }), "1,1", "land before water")
t.equal(lands({ "##" }), "nowhere", "no room at all")

-- The engine's map as that ground.
local def = { width = 2, height = 1, warps = { { x = 0, y = 0 } }, coordEvents = { { x = 1, y = 0 } } }
local made = World.ground(def, { collAt = function(_, x) return x end }, {
  isWalkable = function() return true end, isLedge = function(tile) return tile == 1 end,
  isWater = function() return false end })
t.check(made.land(0, 0) and not made.land(1, 0), "a ledge is not ground")
t.check(made.taken(0, 0) and made.taken(1, 0), "doors and script cells are taken")
t.finish()
