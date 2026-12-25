-- The mods of the Advance Challenge pack as one (src/Pack.lua), for their
-- page (src/ChallengePage.lua): the parts it is being split into
-- (gpicart/adv-challenge, docs/dev/split-plan.md), and Advance Challenge
-- itself with what has not left it.
local MODULE = ...
local Pack = require(MODULE:gsub("ChallengeMods$", "Pack"))

local ChallengeMods = {}

ChallengeMods.IDS = { "adv_difficulty", "adv_scaling", "adv_exp", "adv_challenge" }

function ChallengeMods.exports(find) return Pack.exports(find, ChallengeMods.IDS) end

return ChallengeMods
