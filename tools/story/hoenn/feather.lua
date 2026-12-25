-- Mauville City to the sixth badge.
local Steps = require("tools.story.hoenn.steps")
local S = require("tools.story.hoenn.helper")
local INSTITUTE_ADMIN, STEVEN, KECLEON, WINONA = 3, 31, 7, 1

local function weatherInstitute(game)
  Steps.go(game, "ROUTE118", "ROUTE119", "ROUTE119_WEATHER_INSTITUTE_1F", "ROUTE119_WEATHER_INSTITUTE_2F")
  Steps.talk(game, INSTITUTE_ADMIN, { "no" })
  Steps.flag("FLAG_RECEIVED_CASTFORM")
  return true
end

local function rival(game)
  Steps.go(game, "ROUTE119_WEATHER_INSTITUTE_1F", "ROUTE119", "FORTREE_CITY")
  Steps.item("ITEM_HM02")
  return true
end

local function devonScope(game)
  Steps.go(game, "ROUTE120")
  Steps.talk(game, STEVEN)
  Steps.item("ITEM_DEVON_SCOPE")
  return true
end

-- The gym's gates turn as they are walked through; the engine's own test
-- knows how to look for a way.
local function throughTheGates(game)
  local solve = Steps.engine(2, "winona", "gateSolve")
  local player, leader = require("src.core.game3.player"), S.object(WINONA)
  local function beside(x, y) return math.abs(x - leader.cellX) + math.abs(y - leader.cellY) == 1 end
  for _ = 1, 12 do
    for _, way in ipairs(solve(game, beside) or {}) do
      S.step(game, way)
      if S.busy() then Steps.settle(game) break end
    end
    if beside(player.cellX, player.cellY) then return end
  end
  Steps.must(false, "get through the gates")
end

local function winona(game)
  Steps.go(game, "FORTREE_CITY")
  Steps.talk(game, KECLEON)
  Steps.go(game, "FORTREE_CITY_GYM")
  throughTheGates(game)
  Steps.talk(game, WINONA)
  Steps.flag("FLAG_BADGE06_GET")
  return true
end

return {
  { id = "weather_institute", run = weatherInstitute },
  { id = "route119_rival", run = rival },
  { id = "devon_scope", run = devonScope },
  { id = "winona", run = winona },
}
