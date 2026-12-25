-- What the mods' checks expect, without a game: levels due, the cap, and
-- that every mod checked has its file.
local t = dofile("tools/story/tests/kit.lua").new()
local Inspector = require("tools.story.inspector")
local Witness = require("tools.story.witness")
local Exp = require("tools.story.checks.adv_exp")
local Scaling = require("tools.story.checks.adv_scaling")

for _, id in ipairs(Inspector.CHECKED) do
  local checks = require("tools.story.checks." .. id)
  t.check(checks.stop or checks.visit, id .. " checks something")
end

t.equal(Scaling.due("off", true, 50, 14), 14, "OFF: the game's level")
t.equal(Scaling.due("bosses", false, 50, 14), 14, "BOSSES: an ordinary trainer keeps theirs")
t.equal(Scaling.due("bosses", true, 50, 14), 52, "a boss, two above the player")
t.equal(Scaling.due("all", false, 50, 14), 45, "ALL: a trainer, five below")
t.equal(Scaling.due("all", true, 10, 14), 14, "never below the game's")
t.equal(Scaling.due("all", true, 99, 14), 100, "never above 100")

local party = { { level = 10 }, { level = 20 }, { level = 5, isEgg = true }, { level = 31 }, { level = 2 } }
t.equal(Witness.reference(party), 20, "the average of the three highest, no eggs")
t.equal(Witness.reference({}), 0, "nobody")
local mon = { species = 1, level = 20, exp = 100 }
local record = Witness.before({ trainerId = "7", foeParty = { { species = 2, level = 9, heldItem = 3 } } }, { mon })
mon.exp = 130
Witness.after(record, "win")
t.check(record.trainer == 7 and record.foes[1].item == 3 and record.team[1].expAfter == 130, "a battle written down")

local failed = 0
local inspector = { battles = { record }, check = function(_, ok) if not ok then failed = failed + 1 end end }
Exp.battles(inspector, 21)
t.equal(failed, 0, "EXP below the cap is fine")
Exp.battles(inspector, 20)
t.equal(failed, 1, "EXP at the cap is not")
t.equal(#Exp.CAPS.emerald, 9, "a cap for each count of badges")
t.finish()
