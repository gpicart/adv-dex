-- Mauville City to the fourth badge.
local Steps = require("tools.story.hoenn.steps")
local ROCK_SMASH_DUDE, ATTENDANT, METEORITE, FLANNERY = 1, 1, { 14, 6 }, 1

local function fallarbor(game)
  Steps.go(game, "MAUVILLE_CITY", "MAUVILLE_CITY_HOUSE1")
  Steps.talk(game, ROCK_SMASH_DUDE)
  Steps.go(game, "MAUVILLE_CITY", "ROUTE111")
  Steps.clear(game, 15)
  Steps.go(game, "ROUTE112", "FIERY_PATH", "ROUTE112#6", "ROUTE111", "ROUTE113",
    "FALLARBOR_TOWN")
  return true
end

local function meteorFalls(game)
  Steps.go(game, "ROUTE114", "METEOR_FALLS_1F_1R")
  Steps.at(game, 14, 18)
  Steps.settle(game)
  return true
end

local function mtChimney(game)
  Steps.go(game, "ROUTE114", "FALLARBOR_TOWN", "ROUTE113", "ROUTE111", "ROUTE112", "FIERY_PATH", "ROUTE112#5",
    "ROUTE112_CABLE_CAR_STATION")
  Steps.talk(game, ATTENDANT)
  Steps.go(game, "MT_CHIMNEY")
  Steps.talk(game, 2)
  Steps.press(game, METEORITE[1], METEORITE[2])
  Steps.flag("FLAG_RECEIVED_METEORITE")
  return true
end

-- Down the holes and up the vents, but for those with a trainer in them.
local VENTS = {}
for i, door in ipairs({ 6, 3, 8, 4, 10, 6, 15, 7, 18, 5 }) do
  VENTS[i] = ("LAVARIDGE_TOWN_GYM_%s#%d"):format(i % 2 == 1 and "B1F" or "1F", door)
end

local function flannery(game)
  Steps.go(game, "JAGGED_PASS", "ROUTE112", "LAVARIDGE_TOWN", "LAVARIDGE_TOWN_GYM_1F")
  Steps.go(game, unpack(VENTS))
  Steps.talk(game, FLANNERY)
  Steps.flag("FLAG_BADGE04_GET")
  return true
end

-- The rival waits outside.
local function goGoggles(game)
  Steps.go(game, "LAVARIDGE_TOWN_GYM_B1F#5", "LAVARIDGE_TOWN_GYM_1F#8", "LAVARIDGE_TOWN")
  Steps.settle(game)
  Steps.item("ITEM_GO_GOGGLES")
  return true
end

return {
  { id = "fallarbor", run = fallarbor },
  { id = "meteor_falls", run = meteorFalls },
  { id = "mt_chimney", run = mtChimney },
  { id = "flannery", run = flannery },
  { id = "go_goggles", run = goGoggles },
}
