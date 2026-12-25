-- Pewter City to the second badge.
local Steps = require("tools.story.kanto.steps")
local DOME_FOSSIL, BILL_AS_CLEFAIRY, BILL = 1, 2, 1

local function mtMoon(game)
  Steps.go(game, "ROUTE_3", "ROUTE_4", "MT_MOON_1F", "MT_MOON_B1F#1", "MT_MOON_B2F#1")
  Steps.at(game, 14, 11)
  Steps.talk(game, DOME_FOSSIL)
  Steps.flag("FLAG_GOT_FOSSIL_FROM_MT_MOON")
  Steps.go(game, "MT_MOON_B1F#7", "ROUTE_4", "CERULEAN_CITY")
  return true
end

local function nuggetBridge(game)
  Steps.go(game, "ROUTE_24")
  Steps.beat("TRAINER_RIVAL_CERULEAN_SQUIRTLE")
  Steps.at(game, 11, 15)
  Steps.item("ITEM_NUGGET")
  return true
end

local function bill(game)
  Steps.go(game, "ROUTE_25", "ROUTE_25_SEA_COTTAGE")
  Steps.talk(game, BILL_AS_CLEFAIRY)
  Steps.press(game, 4, 5)
  Steps.talk(game, BILL)
  Steps.item("ITEM_SS_TICKET")
  return true
end

local function misty(game)
  Steps.go(game, "ROUTE_25", "ROUTE_24", "CERULEAN_CITY", "CERULEAN_CITY_GYM")
  Steps.talk(game, 3)
  Steps.flag("FLAG_BADGE02_GET")
  Steps.beat("TRAINER_LEADER_MISTY")
  return true
end

return {
  { id = "mt_moon", run = mtMoon },
  { id = "nugget_bridge", run = nuggetBridge },
  { id = "bill", run = bill },
  { id = "misty", run = misty },
}
