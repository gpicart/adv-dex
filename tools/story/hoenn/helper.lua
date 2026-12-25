-- The engine's story helper, written for Emerald, asking Ruby or Sapphire's
-- maps, flags and names instead.
local EnginePart = require("tools.story.engine_part")
local GAMES = { ruby = { prefix = "RU", version = "ruby" }, sapphire = { prefix = "SA", version = "sapphire" } }

local game = assert(GAMES[os.getenv("ADV_DRIVER_VERSION")], "neither Ruby nor Sapphire")
local S = EnginePart.load("tests/drivers/em_story_util.lua", game)()
S.TRANSLATE = game

-- Their machines are called after what they teach.
local MACHINES = { ITEM_HM02 = "ITEM_HM02_FLY", ITEM_HM03 = "ITEM_HM03_SURF", ITEM_HM08 = "ITEM_HM08_DIVE" }
local item = S.item
function S.item(name) return item(MACHINES[name] or name) end

require("tools.story.spinners").installSlides(S)

package.loaded["tests.drivers.em_story_util"] = S
return S
