-- Dewford Town to the third badge.
local Steps = require("tools.story.hoenn.steps")
local S = require("tools.story.hoenn.helper")
local BRINEY, DOCK, STERN, WALLY, WATTSON = 2, 1, 1, 6, 1

local function slateport(game)
  Steps.go(game, "DEWFORD_TOWN")
  Steps.talk(game, BRINEY, { "SLATEPORT" })
  Steps.reached("ROUTE109")
  Steps.go(game, "SLATEPORT_CITY", "SLATEPORT_CITY_STERNS_SHIPYARD_1F")
  Steps.talk(game, DOCK)
  return true
end

local function museum(game)
  Steps.go(game, "SLATEPORT_CITY", "SLATEPORT_CITY_OCEANIC_MUSEUM_1F", "SLATEPORT_CITY_OCEANIC_MUSEUM_2F")
  Steps.talk(game, STERN)
  Steps.flag("FLAG_DELIVERED_DEVON_GOODS")
  return true
end

local function route110(game)
  Steps.go(game, "SLATEPORT_CITY_OCEANIC_MUSEUM_1F", "SLATEPORT_CITY", "ROUTE110")
  Steps.at(game, 34, 56)
  Steps.var("VAR_ROUTE110_STATE", 1)
  Steps.go(game, "MAUVILLE_CITY")
  return true
end

-- Each switch moves the gym's beams.  Steps on whichever can be reached,
-- round the other ones, until the way to Wattson is open.
local SWITCHES = { { 4, 15 }, { 8, 11 }, { 0, 9 } }

local function around(but)
  local avoid = {}
  for i, cell in ipairs(SWITCHES) do
    if i ~= but then avoid[cell[1] .. "," .. cell[2]] = true end
  end
  return { avoid = avoid, settle = { limit = Steps.PATIENCE } }
end

local function wayTo(game, object)
  return S.path(game, function(x, y) return math.abs(x - object.cellX) + math.abs(y - object.cellY) == 1 end, around())
end

local function openBeams(game)
  local leader = S.object(WATTSON)
  for try = 0, 11 do
    if wayTo(game, leader) then return end
    local number = try % #SWITCHES + 1
    if S.path(game, SWITCHES[number], around(number)) then S.goTo(game, SWITCHES[number], around(number)) end
    Steps.settle(game)
  end
  Steps.must(false, "open the way to Wattson")
end

local function wattson(game)
  Steps.talk(game, WALLY)
  Steps.go(game, "MAUVILLE_CITY_GYM")
  openBeams(game)
  Steps.talk(game, WATTSON)
  Steps.flag("FLAG_BADGE03_GET")
  return true
end

return {
  { id = "slateport", run = slateport },
  { id = "museum", run = museum },
  { id = "route110", run = route110 },
  { id = "wattson", run = wattson },
}
