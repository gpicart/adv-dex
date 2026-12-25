-- Rustboro City to the second badge.
local Steps = require("tools.story.hoenn.steps")
local BRINEY, STEVEN, BRAWLY = 1, 1, 1

local function stolenGoods(game)
  Steps.at(game, 23, 22)
  Steps.var("VAR_RUSTBORO_STATE", 2)
  Steps.go(game, "ROUTE116")
  Steps.go(game, "RUSTURF_TUNNEL")
  Steps.talk(game, 6)
  Steps.flag("FLAG_RECOVERED_DEVON_GOODS")
  return true
end

local function devon(game)
  Steps.go(game, "ROUTE116", "RUSTBORO_CITY")
  Steps.at(game, 30, 11)
  Steps.settle(game)
  Steps.item("ITEM_LETTER")
  Steps.go(game, "RUSTBORO_CITY_DEVON_CORP_2F", "RUSTBORO_CITY_DEVON_CORP_1F", "RUSTBORO_CITY")
  return true
end

local function dewford(game)
  Steps.go(game, "ROUTE104", "PETALBURG_WOODS", "ROUTE104#5", "ROUTE104_MR_BRINEYS_HOUSE")
  Steps.talk(game, BRINEY)
  Steps.reached("DEWFORD_TOWN")
  return true
end

local function letter(game)
  Steps.go(game, "ROUTE106", "GRANITE_CAVE_1F", "GRANITE_CAVE_B1F#2", "GRANITE_CAVE_B2F#2", "GRANITE_CAVE_B1F#3",
    "GRANITE_CAVE_1F#2", "GRANITE_CAVE_STEVENS_ROOM")
  Steps.talk(game, STEVEN)
  Steps.flag("FLAG_DELIVERED_STEVEN_LETTER")
  Steps.go(game, "GRANITE_CAVE_1F", "GRANITE_CAVE_B1F#1", "GRANITE_CAVE_B2F#1", "GRANITE_CAVE_B1F#4",
    "GRANITE_CAVE_1F#3", "ROUTE106", "DEWFORD_TOWN")
  return true
end

local function brawly(game)
  Steps.go(game, "DEWFORD_TOWN_GYM")
  Steps.talk(game, BRAWLY)
  Steps.flag("FLAG_BADGE02_GET")
  return true
end

return {
  { id = "stolen_goods", run = stolenGoods },
  { id = "devon", run = devon },
  { id = "dewford", run = dewford },
  { id = "letter", run = letter },
  { id = "brawly", run = brawly },
}
