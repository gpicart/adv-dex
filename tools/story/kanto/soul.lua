-- Celadon City to the fifth badge and the Safari Zone's prizes, by way of
-- the Pokemon Tower and Route 12's Snorlax.
local Steps = require("tools.story.kanto.steps")
local S = require("tools.story.kanto.helper")
local U = require("tests.drivers.util")
local RIVAL_COMES, SNORLAX, KOGA, TEETH = { 16, 6 }, 5, 7, 1

local function toLavender(game)
  Steps.clear(game, 11)
  Steps.go(game, "ROUTE_7", "UNDERGROUND_PATH_WEST_ENTRANCE", "UNDERGROUND_PATH_EAST_WEST_TUNNEL",
    "UNDERGROUND_PATH_EAST_ENTRANCE", "ROUTE_8", "LAVENDER_TOWN")
end

local function tower(game)
  toLavender(game)
  Steps.go(game, "POKEMON_TOWER_1F", "POKEMON_TOWER_2F")
  Steps.at(game, RIVAL_COMES[1], RIVAL_COMES[2])
  Steps.beat("TRAINER_RIVAL_POKEMON_TOWER_SQUIRTLE")
  Steps.go(game, "POKEMON_TOWER_3F", "POKEMON_TOWER_4F", "POKEMON_TOWER_5F", "POKEMON_TOWER_6F", "POKEMON_TOWER_7F")
  return true
end

local function fuji(game)
  Steps.talk(game, 1)
  S.d.check(S.mapNow() == "FR_LAVENDER_TOWN_VOLUNTEER_POKEMON_HOUSE", "Mr. Fuji takes you home")
  Steps.talk(game, 1)
  Steps.item("ITEM_POKE_FLUTE")
  return true
end

local function snorlax(game)
  Steps.go(game, "LAVENDER_TOWN", "ROUTE_12", "ROUTE_12_NORTH_ENTRANCE_1F", "ROUTE_12#4")
  Steps.clear(game, SNORLAX)
  Steps.go(game, "ROUTE_13", "ROUTE_14", "ROUTE_15", "ROUTE_15_WEST_ENTRANCE_1F", "ROUTE_15#1", "FUCHSIA_CITY")
  return true
end

local function koga(game)
  Steps.go(game, "FUCHSIA_CITY_GYM")
  Steps.talk(game, KOGA)
  Steps.flag("FLAG_BADGE05_GET")
  Steps.beat("TRAINER_LEADER_KOGA")
  return true
end

-- START's RETIRE row, which only the Safari Zone has.
local function retire(game)
  local Menu = require("src.ui.game3.start_menu")
  U.tap(game, "start")
  U.wait(60)
  for i, row in ipairs(Menu.ENTRIES) do
    if row.id == "retire" then Menu.cursor = i end
  end
  U.tap(game, "a")
  U.wait(60)
  Steps.settle(game)
end

local function safari(game)
  Steps.go(game, "FUCHSIA_CITY", "FUCHSIA_CITY_SAFARI_ZONE_ENTRANCE", "SAFARI_ZONE_CENTER", "SAFARI_ZONE_EAST#4",
    "SAFARI_ZONE_NORTH#7", "SAFARI_ZONE_WEST#1")
  Steps.talk(game, TEETH)
  Steps.go(game, "SAFARI_ZONE_SECRET_HOUSE")
  Steps.talk(game, 1)
  Steps.item("ITEM_HM03")
  retire(game)
  S.d.check(S.mapNow() == "FR_FUCHSIA_CITY_SAFARI_ZONE_ENTRANCE", "out of the Safari Zone")
  return true
end

return {
  { id = "pokemon_tower", run = tower },
  { id = "poke_flute", run = fuji },
  { id = "snorlax", run = snorlax },
  { id = "koga", run = koga },
  { id = "safari_zone", run = safari },
}
