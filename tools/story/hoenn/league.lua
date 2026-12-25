-- Sootopolis City to the Hall of Fame and the credits.
local U = require("tests.drivers.util")
local Steps = require("tools.story.hoenn.steps")
local S = require("tools.story.hoenn.helper")
local DOOR_GUARD = 3
-- The way through Victory Road, by the cell of each door.
local ROAD = { { 9, 14 }, { 30, 25 }, { 19, 12 }, { 20, 21 }, { 39, 5 } }
local ELITE_FOUR = {
  { name = "SIDNEY", flag = "SYDNEY", corridor = 5 },
  { name = "PHOEBE", corridor = 1 },
  { name = "GLACIA", corridor = 2 },
  { name = "DRAKE", corridor = 3 },
}

-- Up the falls from the water at their foot.
local function climb(game)
  local Moves, Collision = require("src.core.game3.field_moves"), require("src.core.game3.collision")
  local player = require("src.core.game3.player")
  local function falls(x, y) return Moves.isWaterfallBehavior(Collision.behavior(x, y)) end
  S.goTo(game, function(x, y) return falls(x, y - 1) and not falls(x, y) and Collision.isWater(x, y) end,
    { tries = 30, settle = { limit = Steps.PATIENCE } })
  local foot = player.cellY
  S.face(game, "up")
  U.tap(game, "a")
  U.wait(4)
  S.settle(game, { limit = Steps.PATIENCE, until_ = function() return player.cellY < foot - 6 and not S.busy() end })
  Steps.must(player.cellY < foot - 6, "climb the falls")
end

local function everGrande(game)
  Steps.go(game, "SOOTOPOLIS_CITY")
  Steps.fly(game, "MOSSDEEP_CITY")
  Steps.go(game, "ROUTE127", "ROUTE128", "EVER_GRANDE_CITY")
  climb(game)
  Steps.at(game, 27, 49)
  Steps.flag("FLAG_VISITED_EVER_GRANDE_CITY")
  return true
end

local function victoryRoad(game)
  local toWarp = Steps.engine(4, "victory_road", "toWarp")
  Steps.go(game, "VICTORY_ROAD_1F")
  for i, door in ipairs(ROAD) do Steps.must(toWarp(game, door[1], door[2]), "take door " .. i .. " of Victory Road") end
  Steps.reached("EVER_GRANDE_CITY")
  return true
end

local function eliteFour(game)
  Steps.go(game, "EVER_GRANDE_CITY_POKEMON_LEAGUE")
  Steps.talk(game, DOOR_GUARD)
  for _, one in ipairs(ELITE_FOUR) do
    Steps.go(game, "EVER_GRANDE_CITY_CORRIDOR" .. one.corridor, "EVER_GRANDE_CITY_" .. one.name .. "S_ROOM")
    Steps.settle(game)
    Steps.talk(game, 1)
    Steps.flag("FLAG_DEFEATED_ELITE_4_" .. (one.flag or one.name))
  end
  Steps.go(game, "EVER_GRANDE_CITY_CORRIDOR4")
  return true
end

-- The champion's scene runs on into the Hall, and that one into the credits.
local function hallOfFame(game)
  local Hall, Credits = require("src.ui.game3.hall_of_fame"), require("src.ui.game3.rs.credits")
  S.exitTo(game, Steps.map("EVER_GRANDE_CITY_CHAMPIONS_ROOM"), { avoidWarps = true })
  S.settle(game, { limit = 120000, until_ = Hall.isOpen })
  S.d.check(Hall.isOpen(), "the Hall of Fame opens")
  Steps.flag("FLAG_SYS_GAME_CLEAR")
  S.d.check(Steps.sitThrough(game, Hall.isOpen), "the team is shown in the Hall of Fame")
  S.d.check(Credits.isOpen(), "the credits start")
  S.d.check(Steps.sitThrough(game, Credits.isOpen), "the credits roll to their end")
  U.wait(600)
  return S.d.check(game.phase == "boot", "the credits end on the title")
end

return {
  { id = "ever_grande", run = everGrande },
  { id = "victory_road", run = victoryRoad },
  { id = "elite_four", run = eliteFour },
  { id = "hall_of_fame", run = hallOfFame },
}
