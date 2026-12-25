-- Mossdeep City to the eighth badge.
local Steps = require("tools.story.hoenn.steps")
local S = require("tools.story.hoenn.helper")
local STEVEN, STEVEN_OUTSIDE, WALLACE = 1, 10, 1
local DELTA = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
-- The gym's three floors of thin ice: their rows, the way in and out, and
-- the steps counted when the whole floor has been walked.
local ICE = {
  { rows = { 17, 19 }, start = { 8, 19 }, finish = { 8, 17 }, count = 8 },
  { rows = { 12, 14 }, start = { 8, 14 }, finish = { 8, 12 }, count = 28 },
  { rows = { 6, 9 }, start = { 8, 9 }, finish = { 8, 6 }, count = 67 },
}

local function dive(game)
  Steps.go(game, "MOSSDEEP_CITY_STEVENS_HOUSE")
  Steps.talk(game, STEVEN)
  Steps.item("ITEM_HM08")
  Steps.go(game, "MOSSDEEP_CITY")
  return true
end

local function seafloorCavern(game)
  Steps.go(game, "ROUTE127", "ROUTE128")
  Steps.dive(game, 38, 26, "UNDERWATER4")
  Steps.go(game, "UNDERWATER_SEAFLOOR_CAVERN")
  Steps.surface(game, "SEAFLOOR_CAVERN_ENTRANCE")
  Steps.seek(game, "SEAFLOOR_CAVERN_ROOM3", "SEAFLOOR_CAVERN")
  Steps.open(game, "S_PushableBoulder", 8, 2)
  Steps.go(game, "SEAFLOOR_CAVERN_ROOM8")
  Steps.open(game, "S_PushableBoulder", 5, 3)
  Steps.go(game, "SEAFLOOR_CAVERN_ROOM9")
  Steps.at(game, 17, 42)
  Steps.flag("FLAG_LEGEND_ESCAPED_SEAFLOOR_CAVERN")
  Steps.reached("ROUTE128")
  return true
end

local function sootopolis(game)
  Steps.go(game, "ROUTE127", "ROUTE126")
  Steps.dive(game, 45, 65, "UNDERWATER2")
  Steps.go(game, "UNDERWATER_SOOTOPOLIS_CITY")
  Steps.surface(game, "SOOTOPOLIS_CITY")
  return true
end

local function caveOfOrigin(game)
  Steps.at(game, 25, 6)
  Steps.go(game, "CAVE_OF_ORIGIN_ENTRANCE", "CAVE_OF_ORIGIN_1F", "CAVE_OF_ORIGIN_B1F", "CAVE_OF_ORIGIN_B2F",
    "CAVE_OF_ORIGIN_B3F", "CAVE_OF_ORIGIN_B4F")
  Steps.at(game, 9, 13)
  Steps.flag("FLAG_LEGENDARY_BATTLE_COMPLETED")
  Steps.go(game, "CAVE_OF_ORIGIN_B3F", "CAVE_OF_ORIGIN_B2F", "CAVE_OF_ORIGIN_B1F", "CAVE_OF_ORIGIN_1F",
    "CAVE_OF_ORIGIN_ENTRANCE", "SOOTOPOLIS_CITY")
  return true
end

local function stepTo(game, dir)
  local player = require("src.core.game3.player")
  local x, y = player.cellX + DELTA[dir][1], player.cellY + DELTA[dir][2]
  for _ = 1, 6 do
    S.step(game, dir)
    Steps.settle(game)
    if player.cellX == x and player.cellY == y then return end
  end
  Steps.must(false, "step on the ice at " .. x .. "," .. y)
end

-- Over every tile of a floor once, for its stairs to appear.
local function crossIce(game, floor)
  local plan = Steps.engine(3, "juan", "icePath")
  Steps.at(game, floor.start[1], floor.start[2] + 1)
  local path = Steps.must(plan(game, floor.rows, floor.start, floor.finish), "see a way over the ice")
  stepTo(game, "up")
  for _, dir in ipairs(path) do stepTo(game, dir) end
  local function walked() return S.var("VAR_ICE_STEP_COUNT") >= floor.count end
  S.settle(game, { limit = 6000, until_ = function() return walked() and not S.busy() end })
  Steps.must(walked(), "make the stairs appear")
  stepTo(game, "up")
  stepTo(game, "up")
end

-- Steven waits at the gym's door.
local function wallace(game)
  Steps.talk(game, STEVEN_OUTSIDE)
  Steps.go(game, "SOOTOPOLIS_CITY_GYM_1F")
  S.canSurf = false
  for _, floor in ipairs(ICE) do crossIce(game, floor) end
  Steps.talk(game, WALLACE)
  Steps.flag("FLAG_BADGE08_GET")
  return true
end

return {
  { id = "dive", run = dive },
  { id = "seafloor_cavern", run = seafloorCavern },
  { id = "sootopolis", run = sootopolis },
  { id = "cave_of_origin", run = caveOfOrigin },
  { id = "wallace", run = wallace },
}
