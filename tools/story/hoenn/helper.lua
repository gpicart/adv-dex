-- The engine's story helper, written for Emerald, asking Ruby or Sapphire's
-- maps, flags and names instead.
local EnginePart = require("tools.story.engine_part")
local GAMES = { ruby = { prefix = "RU", version = "ruby" }, sapphire = { prefix = "SA", version = "sapphire" } }

local game = assert(GAMES[os.getenv("ADV_DRIVER_VERSION")], "neither Ruby nor Sapphire")
local S = EnginePart.load("tests/drivers/em_story_util.lua", game)()
S.TRANSLATE = game

-- Their machines are called after what they teach.
local MACHINES = {}
for number, move in ipairs({ "CUT", "FLY", "SURF", "STRENGTH", "FLASH", "ROCK_SMASH", "WATERFALL", "DIVE" }) do
  MACHINES["ITEM_HM0" .. number] = ("ITEM_HM0%d_%s"):format(number, move)
end
local item = S.item
function S.item(name) return item(MACHINES[name] or name) end

require("tools.story.spinners").installSlides(S)

package.loaded["tests.drivers.em_story_util"] = S
return S
