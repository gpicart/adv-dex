-- Fuchsia City to the sixth badge: Strength, and Silph Co. from the Card Key
-- to Giovanni.
local Steps = require("tools.story.kanto.steps")
local CARD_KEY, SABRINA = 8, 7

local function strength(game)
  Steps.go(game, "FUCHSIA_CITY", "FUCHSIA_CITY_WARDENS_HOUSE")
  Steps.talk(game, 1)
  Steps.item("ITEM_HM04")
  return true
end

local function saffron(game)
  Steps.go(game, "FUCHSIA_CITY", "ROUTE_15", "ROUTE_15_WEST_ENTRANCE_1F", "ROUTE_15#2", "ROUTE_14", "ROUTE_13",
    "ROUTE_12", "ROUTE_12_NORTH_ENTRANCE_1F", "ROUTE_12#2", "LAVENDER_TOWN", "ROUTE_8", "ROUTE_8_WEST_ENTRANCE",
    "SAFFRON_CITY")
  return true
end

local function cardKey(game)
  Steps.go(game, "SILPH_CO_1F", "SILPH_CO_2F", "SILPH_CO_3F#1", "SILPH_CO_4F", "SILPH_CO_5F#1")
  -- A guard blocks the way round the pad; coming back by it lands past him.
  Steps.go(game, "SILPH_CO_9F#2", "SILPH_CO_5F#4")
  Steps.talk(game, CARD_KEY)
  Steps.item("ITEM_CARD_KEY")
  Steps.go(game, "SILPH_CO_9F#2", "SILPH_CO_5F#4", "SILPH_CO_3F#2")
  Steps.press(game, 21, 12)
  return true
end

local function silph(game)
  Steps.go(game, "SILPH_CO_7F#5")
  Steps.at(game, 2, 5)
  Steps.beat("TRAINER_RIVAL_SILPH_SQUIRTLE")
  Steps.go(game, "SILPH_CO_11F")
  Steps.press(game, 5, 17)
  Steps.at(game, 5, 15)
  Steps.beat("TRAINER_BOSS_GIOVANNI_2")
  Steps.talk(game, 1)
  Steps.item("ITEM_MASTER_BALL")
  return true
end

local function sabrina(game)
  Steps.go(game, "SILPH_CO_7F#2", "SILPH_CO_3F#3", "SILPH_CO_2F#1", "SILPH_CO_1F", "SAFFRON_CITY")
  Steps.go(game, "SAFFRON_CITY_GYM", "SAFFRON_CITY_GYM#33", "SAFFRON_CITY_GYM#28", "SAFFRON_CITY_GYM#5",
    "SAFFRON_CITY_GYM#21")
  Steps.talk(game, SABRINA)
  Steps.flag("FLAG_BADGE06_GET")
  Steps.beat("TRAINER_LEADER_SABRINA")
  return true
end

return {
  { id = "strength", run = strength },
  { id = "saffron", run = saffron },
  { id = "card_key", run = cardKey },
  { id = "silph_co", run = silph },
  { id = "sabrina", run = sabrina },
}
