-- Moves' animations in a battle that ends by itself: once from the player's
-- Pokemon, once from the foe's, one move after another.  B ends it before.
--
-- It takes the place of the battle's first turn: from then on the battle has
-- a phase of its own, which the engine draws and does not act on.
local AnimShow = {}
AnimShow.__index = AnimShow

AnimShow.PHASE = "adv_debug_show"
AnimShow.READ_FRAMES = 25    -- how long the battle's first messages stay
AnimShow.NAME_FRAMES = 30    -- and a move's name before it
local DAMAGE = 50

-- parts: the engine's Battle, BattleUi, BattleAnim, Message and Runtime.
function AnimShow.new(parts)
  return setmetatable({ parts = parts, steps = nil, wait = 0 }, AnimShow)
end

-- `moves`: { { id, name, power, times } ... }; `times`: a move that hits
-- several times plays once a hit, and one of two turns once a turn.
function AnimShow.stepsOf(moves)
  local steps = {}
  for _, move in ipairs(moves) do
    steps[#steps + 1] = { text = move.name }
    for _, side in ipairs({ "player", "enemy" }) do
      for time = 1, move.times or 1 do
        steps[#steps + 1] = { id = move.id, power = move.power, side = side, turn = time - 1 }
      end
    end
  end
  return steps
end

function AnimShow:play(moves) self.steps, self.wait = AnimShow.stepsOf(moves), 0 end
function AnimShow:stop() self.steps = nil end

-- Both Pokemon in sight and in their places: Fly, Whirlwind or Baton Pass
-- leave them as the battle needs them next, not as a show does.
function AnimShow:standUp()
  for battler = 0, 1 do
    local at = self.parts.BattleAnim.present(battler)
    at.visible, at.alpha, at.rotation = true, 1, 0
    at.ox, at.oy, at.scale, at.sx, at.sy = 0, 0, 1, 1, 1
  end
end

function AnimShow:launch(step)
  if step.turn == 0 then self:standUp() end
  local ours = step.side == "player"
  self.parts.BattleAnim.launchMove(step.id, {
    attackerSide = step.side, targetSide = ours and "enemy" or "player",
    attackerId = ours and 0 or 1, targetId = ours and 1 or 0,
    damage = DAMAGE, power = step.power, turn = step.turn,
  })
end

-- The battle's own messages go on without A.
function AnimShow:turnPage()
  local Message = self.parts.Message
  if not Message.isWaiting() then self.wait = 0 return end
  self.wait = self.wait + 1
  if self.wait < AnimShow.READ_FRAMES then return end
  self.wait = 0
  Message.advance()
end

function AnimShow:nextStep()
  local step = table.remove(self.steps, 1)
  if not step then
    self:stop()
    return self.parts.Battle.abort("run")
  end
  if step.text then return self.parts.BattleUi.pushTimed(step.text, AnimShow.NAME_FRAMES) end
  self:launch(step)
end

-- One frame, before the battle's own.
function AnimShow:tick()
  local Battle, Ui = self.parts.Battle, self.parts.BattleUi
  if not self.steps or not Battle.isActive() then return end
  if self.parts.Runtime._game.input:wasPressed("b") then self.steps = {} end
  if Battle._phase == "command" then Battle._phase, Ui._mode = AnimShow.PHASE, "none" end
  if Battle._phase ~= AnimShow.PHASE then return self:turnPage() end
  if not self.parts.BattleAnim.busy() and Ui.pump() then self:nextStep() end
end

function AnimShow:install()
  local Battle = self.parts.Battle
  local update = Battle.update
  Battle.update = function(...)
    self:tick()
    return update(...)
  end
end

return AnimShow
