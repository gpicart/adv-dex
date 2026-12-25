-- Fortree City to the seventh badge.
local Steps = require("tools.story.hoenn.steps")
local S = require("tools.story.hoenn.helper")
local STERN, ADMIN, TATE_AND_LIZA = 11, 1, 1
-- What turns the red arrows of the gym's floor.
local SWITCHES = { { 2, 7 }, { 8, 10 }, { 17, 15 }, { 5, 24 } }
-- The tile past the leaders that takes back to the entrance.
local WAY_OUT = { 12, 3 }
-- Each game's team has its hideout in the cove, behind the same guards.
local HIDEOUTS = {
  ruby = {
    into = { "MAGMA_HIDEOUT_1F", "MAGMA_HIDEOUT_B1F", "MAGMA_HIDEOUT_B1F#7", "MAGMA_HIDEOUT_B2F#1",
      "MAGMA_HIDEOUT_B1F#3", "MAGMA_HIDEOUT_B1F#11", "MAGMA_HIDEOUT_B1F#9", "MAGMA_HIDEOUT_B2F#3",
      "MAGMA_HIDEOUT_B2F#5" },
    out = { "MAGMA_HIDEOUT_B1F#5", "MAGMA_HIDEOUT_1F", "LILYCOVE_CITY" },
  },
  sapphire = {
    into = { "AQUA_HIDEOUT_1F", "AQUA_HIDEOUT_B1F", "AQUA_HIDEOUT_B1F#9", "AQUA_HIDEOUT_B1F#7", "AQUA_HIDEOUT_B2F#1",
      "AQUA_HIDEOUT_B2F#6", "AQUA_HIDEOUT_B1F#4", "AQUA_HIDEOUT_B2F#2", "AQUA_HIDEOUT_B2F#9" },
    out = { "AQUA_HIDEOUT_B1F#5", "AQUA_HIDEOUT_1F", "LILYCOVE_CITY" },
  },
}

local function lilycove(game)
  Steps.go(game, "ROUTE120", "ROUTE121")
  Steps.at(game, 25, 8)
  Steps.go(game, "LILYCOVE_CITY")
  return true
end

local function mtPyre(game)
  Steps.go(game, "ROUTE121", "ROUTE122", "MT_PYRE_1F", "MT_PYRE_EXTERIOR", "MT_PYRE_SUMMIT")
  Steps.at(game, 23, 7)
  Steps.flag("FLAG_RECEIVED_RED_OR_BLUE_ORB")
  Steps.go(game, "MT_PYRE_EXTERIOR")
  return true
end

local function harbor(game)
  Steps.fly(game, "SLATEPORT_CITY")
  Steps.talk(game, STERN)
  Steps.reached("SLATEPORT_CITY_HARBOR")
  Steps.at(game, 8, 12)
  Steps.go(game, "SLATEPORT_CITY")
  return true
end

local function hideout(game)
  local den = HIDEOUTS[S.TRANSLATE.version]
  Steps.fly(game, "LILYCOVE_CITY")
  Steps.go(game, unpack(den.into))
  Steps.talk(game, ADMIN)
  Steps.flag("FLAG_EVIL_TEAM_ESCAPED_IN_SUBMARINE")
  Steps.go(game, unpack(den.out))
  return true
end

local function tateAndLiza(game)
  Steps.go(game, "ROUTE124", "MOSSDEEP_CITY", "MOSSDEEP_CITY_GYM")
  Steps.switches(game, SWITCHES, TATE_AND_LIZA)
  Steps.talk(game, TATE_AND_LIZA)
  Steps.flag("FLAG_BADGE07_GET")
  Steps.at(game, WAY_OUT[1], WAY_OUT[2])
  Steps.go(game, "MOSSDEEP_CITY")
  return true
end

return {
  { id = "lilycove", run = lilycove },
  { id = "mt_pyre", run = mtPyre },
  { id = "slateport_harbor", run = harbor },
  { id = "hideout", run = hideout },
  { id = "tate_and_liza", run = tateAndLiza },
}
