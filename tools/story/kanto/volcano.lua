-- Saffron City to the seventh badge: Diglett's Cave, the sea south of
-- Pallet Town and Cinnabar's mansion.
local Steps = require("tools.story.kanto.steps")
local S = require("tools.story.kanto.helper")
local SECRET_KEY, BLAINE = 6, 8

local function digletts(game)
  Steps.go(game, "SAFFRON_CITY_GYM#6", "SAFFRON_CITY_GYM#23", "SAFFRON_CITY_GYM#26", "SAFFRON_CITY_GYM#4",
    "SAFFRON_CITY", "ROUTE_6_NORTH_ENTRANCE", "ROUTE_6", "VERMILION_CITY", "ROUTE_11")
  Steps.go(game, "DIGLETTS_CAVE_SOUTH_ENTRANCE", "DIGLETTS_CAVE_B1F", "DIGLETTS_CAVE_NORTH_ENTRANCE", "ROUTE_2#4")
  Steps.clear(game, 4)
  Steps.go(game, "ROUTE_2_EAST_BUILDING", "ROUTE_2#6")
  Steps.clear(game, 1)
  Steps.go(game, "VIRIDIAN_CITY", "ROUTE_1", "PALLET_TOWN")
  return true
end

local function cinnabar(game)
  S.canSurf = true
  Steps.go(game, "ROUTE_21_NORTH", "ROUTE_21_SOUTH", "CINNABAR_ISLAND")
  return true
end

-- One statue's switch moves every gate of the mansion.
local MANSION = { top = { 12, 5 }, basementDoor = { 24, 29 }, basementNorth = { 27, 5 } }

local function throwSwitch(game, name)
  local before = S.flag("FLAG_POKEMON_MANSION_SWITCH_STATE")
  for _ = 1, 3 do
    Steps.press(game, MANSION[name][1], MANSION[name][2])
    if S.flag("FLAG_POKEMON_MANSION_SWITCH_STATE") ~= before then return end
  end
  Steps.must(false, "throw the switch " .. name)
end

local function mansion(game)
  Steps.go(game, "POKEMON_MANSION_1F#2", "POKEMON_MANSION_2F#3", "POKEMON_MANSION_3F#1")
  throwSwitch(game, "top")
  Steps.go(game, "POKEMON_MANSION_1F#9", "POKEMON_MANSION_B1F")
  throwSwitch(game, "basementDoor")
  throwSwitch(game, "basementNorth")
  Steps.talk(game, SECRET_KEY)
  Steps.item("ITEM_SECRET_KEY")
  throwSwitch(game, "basementNorth")
  throwSwitch(game, "basementDoor")
  Steps.go(game, "POKEMON_MANSION_1F", "CINNABAR_ISLAND")
  return true
end

local function blaine(game)
  Steps.go(game, "CINNABAR_ISLAND_GYM")
  for person = 1, 7 do Steps.talk(game, person) end
  Steps.talk(game, BLAINE)
  Steps.flag("FLAG_BADGE07_GET")
  Steps.beat("TRAINER_LEADER_BLAINE")
  return true
end

return {
  { id = "digletts_cave", run = digletts },
  { id = "cinnabar", run = cinnabar },
  { id = "mansion", run = mansion },
  { id = "blaine", run = blaine },
}
