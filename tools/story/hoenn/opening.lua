-- From the title to the first Pokemon, in Birch's lab.
local S = require("tools.story.hoenn.helper")
local U = require("tests.drivers.util")
local Steps = require("tools.story.hoenn.steps")
local Opening = {}

local function waitFor(done, frames)
  for _ = 1, frames do
    if done() then return true end
    U.wait(1)
  end
  return done()
end

local function newGame(game)
  waitFor(function() return game.phase == "boot" and game.boot end, 900)
  game:_handleBootAction({ action = "new_game", name = "BRENDAN", gender = 0 })
  waitFor(function() return S.mapNow() end, 900)
  local Truck = require("src.core.game3.truck_sequence")
  waitFor(function() return not Truck.isRunning() end, 4000)
  S.d.check(S.mapNow() == Steps.map("INSIDE_OF_TRUCK"), "a new game starts in the truck")
end

-- Taps A while the screen `module` is up; Up first, as its questions open
-- on NO.
local function through(game, module)
  local screen = require("src.ui.game3.rse." .. module)
  Steps.must(waitFor(function() return screen.isOpen() end, 600), "open " .. module)
  for _ = 1, 200 do
    if not screen.isOpen() then return end
    U.tap(game, "up")
    U.wait(4)
    U.tap(game, "a")
    U.wait(20)
  end
  Steps.must(false, "leave " .. module)
end

-- A in front of x, y without waiting for what it opens.
local function touch(game, x, y)
  Steps.at(game, x, y + 1)
  S.face(game, "up")
  U.tap(game, "a")
  S.settle(game, { limit = 300, until_ = function() return not S.busy() end })
end

local function setClock(game)
  for _ = 1, 6 do
    if S.mapNow() ~= Steps.map("INSIDE_OF_TRUCK") then break end
    S.step(game, "right")
    S.settle(game, { limit = 600 })
  end
  Steps.settle(game)
  Steps.go(game, "LITTLEROOT_TOWN_BRENDANS_HOUSE_2F")
  touch(game, 5, 1)
  through(game, "wall_clock")
  Steps.settle(game)
  Steps.flag("FLAG_SYS_CLOCK_SET")
end

local function starter(game)
  Steps.go(game, "LITTLEROOT_TOWN_BRENDANS_HOUSE_1F", "LITTLEROOT_TOWN", "LITTLEROOT_TOWN_MAYS_HOUSE_1F",
    "LITTLEROOT_TOWN_MAYS_HOUSE_2F")
  Steps.talk(game, 1)
  Steps.var("VAR_LITTLEROOT_STATE", 1)
  Steps.go(game, "LITTLEROOT_TOWN_MAYS_HOUSE_1F", "LITTLEROOT_TOWN")
  Steps.at(game, 11, 1)
  Steps.go(game, "ROUTE101")
  Steps.at(game, 7, 15)
  touch(game, 7, 14)
  through(game, "starter_choose")
  Steps.settle(game, { "no", "yes" })
end

function Opening.run(game)
  newGame(game)
  setClock(game)
  starter(game)
  S.d.check(#S.session().party == 1, "a first Pokemon")
  S.d.check(S.mapNow() == Steps.map("LITTLEROOT_TOWN_PROFESSOR_BIRCHS_LAB"), "Birch takes you to his lab")
  return true
end

return Opening
