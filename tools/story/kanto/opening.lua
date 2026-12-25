-- From the title to the first battle in Oak's lab.
local S = require("tools.story.kanto.helper")
local U = require("tests.drivers.util")
local Steps = require("tools.story.kanto.steps")
local Opening = { BALL = 7 }

local function newGame(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "RED", gender = 0 })
  for _ = 1, 900 do
    if S.mapNow() and not S.busy() then break end
    U.wait(1)
  end
  S.d.check(S.mapNow() == "FR_PLAYERS_HOUSE_2F", "a new game starts in the bedroom")
end

function Opening.run(game)
  newGame(game)
  Steps.go(game, "PLAYERS_HOUSE_1F", "PALLET_TOWN")
  Steps.at(game, 12, 1)
  Steps.settle(game)
  S.d.check(S.mapNow() == "FR_OAKS_LAB", "Oak stops you and takes you to his lab")
  Steps.talk(game, Opening.BALL, { "yes", "no" })
  S.d.check(#S.session().party == 1, "a first Pokemon")
  Steps.at(game, 6, 8)
  Steps.settle(game)
  Steps.var("VAR_MAP_SCENE_PALLET_TOWN_PROFESSOR_OAKS_LAB", 4)
  return true
end

return Opening
