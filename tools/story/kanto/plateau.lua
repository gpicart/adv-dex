-- Cinnabar Island to the Hall of Fame.
local Steps = require("tools.story.kanto.steps")
local S = require("tools.story.kanto.helper")
local U = require("tests.drivers.util")
local GIOVANNI = 8

-- Bill waits outside the gym with a boat to the Sevii Islands, and takes no
-- for an answer.
local function giovanni(game)
  local mat = game.data.maps[S.mapNow()].warps[2]
  S.goTo(game, { mat.x, mat.y }, { goalBlocked = true })
  S.step(game, "down")
  Steps.settle(game, { "no" })
  Steps.go(game, "ROUTE_21_SOUTH", "ROUTE_21_NORTH", "PALLET_TOWN", "ROUTE_1", "VIRIDIAN_CITY", "VIRIDIAN_CITY_GYM")
  Steps.talk(game, GIOVANNI)
  Steps.flag("FLAG_BADGE08_GET")
  Steps.beat("TRAINER_LEADER_GIOVANNI")
  return true
end

local function route23(game)
  Steps.go(game, "VIRIDIAN_CITY", "ROUTE_22")
  Steps.at(game, 33, 5)
  Steps.beat("TRAINER_RIVAL_ROUTE22_LATE_SQUIRTLE")
  Steps.go(game, "ROUTE_22_NORTH_ENTRANCE", "ROUTE_23", "VICTORY_ROAD_1F")
  return true
end

local function victoryRoad(game)
  Steps.push(game, 5, 20, 16, { 11, 20 })
  Steps.go(game, "VICTORY_ROAD_2F#1")
  Steps.push(game, 11, 2, 19)
  Steps.go(game, "VICTORY_ROAD_3F#2")
  Steps.push(game, 10, 7, 7)
  Steps.push(game, 8, 34, 18, { 34, 18 })
  Steps.go(game, "VICTORY_ROAD_2F#9")
  Steps.push(game, 12, 14, 19)
  Steps.go(game, "VICTORY_ROAD_3F#4", "VICTORY_ROAD_2F#4", "ROUTE_23", "INDIGO_PLATEAU_EXTERIOR")
  return true
end

local ELITE_FOUR = {
  { room = "LORELEIS", trainer = "LORELEI" },
  { room = "BRUNOS", trainer = "BRUNO" },
  { room = "AGATHAS", trainer = "AGATHA" },
  { room = "LANCES", trainer = "LANCE" },
}

local function eliteFour(game)
  Steps.go(game, "INDIGO_PLATEAU_POKEMON_CENTER_1F")
  for _, one in ipairs(ELITE_FOUR) do
    Steps.go(game, "POKEMON_LEAGUE_" .. one.room .. "_ROOM")
    Steps.settle(game)
    Steps.talk(game, 1)
    Steps.flag("FLAG_DEFEATED_" .. one.trainer)
  end
  return true
end

-- Presses A while the screen `isOpen` says is up; true once it has closed.
local function sitThrough(game, isOpen)
  for _ = 1, 40000 do
    if not isOpen() then return true end
    U.tap(game, "a")
    U.wait(5)
  end
  return false
end

-- The champion waits up the stairs; the scene after him ends on the title.
local function hallOfFame(game)
  local Hall, Credits = require("src.ui.game3.hall_of_fame"), require("src.ui.game3.credits")
  S.exitTo(game, "FR_POKEMON_LEAGUE_CHAMPIONS_ROOM", { avoidWarps = true })
  S.settle(game, { limit = 60000, until_ = Hall.isOpen })
  S.d.check(Hall.isOpen(), "the Hall of Fame opens")
  Steps.flag("FLAG_SYS_GAME_CLEAR")
  S.d.check(sitThrough(game, Hall.isOpen), "the team is shown in the Hall of Fame")
  S.settle(game, { limit = 60000, until_ = Credits.isOpen })
  S.d.check(Credits.isOpen(), "outside the League the credits start")
  S.d.check(sitThrough(game, Credits.isOpen), "the credits roll to their end")
  U.wait(600)
  return S.d.check(game.phase == "boot", "the credits end on the title")
end

return {
  { id = "giovanni", run = giovanni },
  { id = "route_23", run = route23 },
  { id = "victory_road", run = victoryRoad },
  { id = "elite_four", run = eliteFour },
  { id = "hall_of_fame", run = hallOfFame },
}
