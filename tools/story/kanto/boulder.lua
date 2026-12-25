-- Pallet Town to the first badge.
local Steps = require("tools.story.kanto.steps")
local S = require("tools.story.kanto.helper")

local function parcel(game)
  Steps.go(game, "PALLET_TOWN", "ROUTE_1", "VIRIDIAN_CITY", "VIRIDIAN_CITY_MART")
  Steps.item("ITEM_OAKS_PARCEL")
  return true
end

local function pokedex(game)
  Steps.go(game, "VIRIDIAN_CITY", "ROUTE_1", "PALLET_TOWN", "OAKS_LAB")
  Steps.talk(game, 4)
  Steps.flag("FLAG_SYS_POKEDEX_GET")
  S.d.check(not S.hasItem("ITEM_OAKS_PARCEL"), "Oak has his parcel")
  return true
end

local function forest(game)
  Steps.go(game, "PALLET_TOWN", "ROUTE_1", "VIRIDIAN_CITY", "ROUTE_2", "ROUTE_2_VIRIDIAN_FOREST_SOUTH_ENTRANCE",
    "VIRIDIAN_FOREST", "ROUTE_2_VIRIDIAN_FOREST_NORTH_ENTRANCE", "ROUTE_2", "PEWTER_CITY")
  return true
end

local function brock(game)
  Steps.go(game, "PEWTER_CITY_GYM")
  Steps.talk(game, 1)
  Steps.flag("FLAG_BADGE01_GET")
  Steps.beat("TRAINER_LEADER_BROCK")
  return true
end

return {
  { id = "parcel", run = parcel },
  { id = "pokedex", run = pokedex },
  { id = "viridian_forest", run = forest },
  { id = "brock", run = brock },
}
