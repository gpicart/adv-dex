-- The trainers' levels: the game's own, or raised to follow the player's.
local Witness = require("tools.story.witness")
local Scaling = { BOSS = 2, TRAINER = -5 }

-- The level due for a team's highest, from the game's own highest.
function Scaling.due(mode, boss, reference, native)
  if mode == "off" or (mode == "bosses" and not boss) then return native end
  return math.min(100, math.max(native, reference + (boss and Scaling.BOSS or Scaling.TRAINER)))
end

local function checkOne(t, own, battle)
  local row = require("src.core.game3.scripting.trainers").get(battle.trainer)
  local bosses, native = own.bosses(), Witness.top(row and row.party)
  if native == 0 or bosses:untouched(battle.trainer) then return end
  local boss = bosses:isBoss(battle.trainer, row.class or row.trainerClass)
  local due, top = Scaling.due(own.option("levelScaling"), boss, battle.reference, native), Witness.top(battle.foes)
  t:check(top == due, ("trainer %d%s: top level %d, %d due (the game's %d, the player's %d)"):format(
    battle.trainer, boss and ", a boss" or "", top, due, native, battle.reference))
end

function Scaling.stop(t, own)
  for _, battle in ipairs(t.battles) do
    -- Two trainers side by side share one team: neither's levels alone.
    if battle.trainer and not battle.second then checkOne(t, own, battle) end
  end
end

return Scaling
