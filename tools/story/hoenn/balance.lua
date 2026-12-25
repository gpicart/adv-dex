-- Lavaridge Town to the fifth badge.
local Steps = require("tools.story.hoenn.steps")
local NORMAN, WALLYS_FATHER = 1, 1
-- The rooms on the way up: who to beat, and the door that opens then.
local ROOMS = {
  { trainer = 3, door = { 1, 79 } },
  { trainer = 4, door = { 7, 40 } },
  { trainer = 7, door = { 7, 14 } },
}

local function toPetalburg(game)
  Steps.go(game, "ROUTE112", "ROUTE111")
  Steps.clear(game, 15)
  Steps.go(game, "MAUVILLE_CITY", "ROUTE117", "VERDANTURF_TOWN", "RUSTURF_TUNNEL")
  Steps.clear(game, 2)
  Steps.go(game, "ROUTE116", "RUSTBORO_CITY", "ROUTE104", "PETALBURG_WOODS", "ROUTE104#5", "PETALBURG_CITY")
  return true
end

local function norman(game)
  Steps.go(game, "PETALBURG_CITY_GYM")
  Steps.press(game, 1, 105)
  for _, room in ipairs(ROOMS) do
    Steps.talk(game, room.trainer)
    Steps.press(game, unpack(room.door))
  end
  Steps.talk(game, NORMAN)
  Steps.flag("FLAG_BADGE05_GET")
  return true
end

-- Down through the rooms again, to Wally's father.
local function surf(game)
  Steps.go(game, "PETALBURG_CITY_GYM#33", "PETALBURG_CITY_GYM#21", "PETALBURG_CITY_GYM#9", "PETALBURG_CITY_GYM#3",
    "PETALBURG_CITY", "PETALBURG_CITY_WALLYS_HOUSE")
  Steps.talk(game, WALLYS_FATHER)
  Steps.item("ITEM_HM03")
  Steps.go(game, "PETALBURG_CITY", "ROUTE104", "PETALBURG_WOODS", "ROUTE104#3", "RUSTBORO_CITY", "ROUTE116",
    "RUSTURF_TUNNEL", "VERDANTURF_TOWN", "ROUTE117", "MAUVILLE_CITY")
  return true
end

return {
  { id = "to_petalburg", run = toPetalburg },
  { id = "norman", run = norman },
  { id = "surf", run = surf },
}
