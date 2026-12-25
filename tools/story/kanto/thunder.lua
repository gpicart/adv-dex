-- Cerulean City to the third badge.
local Steps = require("tools.story.kanto.steps")
local S = require("tools.story.kanto.helper")
local CUT_TREE, CAPTAIN, SURGE = 7, 1, 1
-- The gym's bins, five to a row.
local BINS = { ACROSS = 5, X = 1, Y = 10, APART = 2 }

local function burgledHouse(game)
  Steps.go(game, "CERULEAN_CITY", "CERULEAN_CITY_HOUSE2", "CERULEAN_CITY#10")
  Steps.at(game, 33, 7)
  Steps.item("ITEM_TM28")
  return true
end

local function vermilion(game)
  Steps.go(game, "ROUTE_5", "UNDERGROUND_PATH_NORTH_ENTRANCE", "UNDERGROUND_PATH_NORTH_SOUTH_TUNNEL",
    "UNDERGROUND_PATH_SOUTH_ENTRANCE", "ROUTE_6", "VERMILION_CITY")
  return true
end

local function ssAnne(game)
  Steps.go(game, "SSANNE_EXTERIOR", "SSANNE_1F_CORRIDOR", "SSANNE_2F_CORRIDOR#1", "SSANNE_CAPTAINS_OFFICE")
  Steps.beat("TRAINER_RIVAL_SS_ANNE_SQUIRTLE")
  Steps.talk(game, CAPTAIN)
  Steps.item("ITEM_HM01")
  Steps.go(game, "SSANNE_2F_CORRIDOR", "SSANNE_1F_CORRIDOR")
  Steps.carried(game, "SSANNE_EXTERIOR", "VERMILION_CITY")
  Steps.flag("FLAG_HIDE_SS_ANNE")
  return true
end

-- The two bins with the switches are drawn when the gym opens, and the
-- second one again after each miss.
local function bin(number)
  local row, column = math.floor((number - 1) / BINS.ACROSS), (number - 1) % BINS.ACROSS
  return BINS.X + column * BINS.APART, BINS.Y + row * BINS.APART
end

-- Again when a trainer cuts in and the A goes to them.
local function openTheDoor(game)
  for _ = 1, 5 do
    for _, name in ipairs({ "VAR_TEMP_0", "VAR_TEMP_1" }) do Steps.press(game, bin(S.var(name))) end
    if S.flag("FLAG_FOUND_BOTH_VERMILION_GYM_SWITCHES") then return end
  end
  Steps.must(false, "find both switches")
end

local function surge(game)
  Steps.talk(game, CUT_TREE)
  Steps.go(game, "VERMILION_CITY_GYM")
  openTheDoor(game)
  Steps.talk(game, SURGE)
  Steps.flag("FLAG_BADGE03_GET")
  Steps.beat("TRAINER_LEADER_LT_SURGE")
  return true
end

return {
  { id = "burgled_house", run = burgledHouse },
  { id = "vermilion", run = vermilion },
  { id = "ss_anne", run = ssAnne },
  { id = "surge", run = surge },
}
