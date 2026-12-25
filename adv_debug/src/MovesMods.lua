-- The mods of the Advance Moves pack as one, for their page
-- (src/MovesPage.lua): the parts it is being split into (gpicart/adv-moves,
-- docs/dev/pack-plan.md), and Advance Moves itself with what has not left it.
local MODULE = ...
local Pack = require(MODULE:gsub("MovesMods$", "Pack"))

local MovesMods = {}

-- In load order.  Advance Moves goes after the parts: it repeats some of
-- what they answer.
MovesMods.IDS = { "adv_fairy", "adv_movesets", "adv_items", "adv_split", "adv_learn", "adv_moves" }

-- Whatever any of them exports; nil when none that has something is there.
function MovesMods.exports(find)
  local there = {}
  for _, id in ipairs(MovesMods.IDS) do
    local other = find(id)
    if other and next(other.exports or {}) then there[#there + 1] = other.exports end
  end
  return there[1] and Pack.any({}, there) or nil
end

return MovesMods
