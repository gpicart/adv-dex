-- The engine's battle player, with the sturdy team and a way out of the three
-- things it does not see: a line left waiting, the Pokedex page after a first
-- catch, and a battle that stands still.
local Sturdy = require("tools.story.sturdy")
local Witness = require("tools.story.witness")
local Battles = { WAITING = 300, STILL = 8000 }

-- Says how many frames nothing changed: same turn, no new line.
function Battles.stillness()
  local last, frames
  return function(turn, lines)
    local now = tostring(turn) .. "/" .. lines
    frames = now == last and frames + 1 or 0
    last = now
    return frames
  end
end

local function where(state, phase, Ui)
  return ("a battle stood still: trainer %s, turn %s, phase %s, menu %s"):format(
    tostring(state.trainerId), tostring(state.turn), tostring(phase), tostring(Ui._mode))
end

-- Runs before each frame the engine's player plays.
local function watcher(game, U)
  local Ui = require("src.core.game3.battle.ui")
  local still = Battles.stillness()
  return function(state, phase)
    if not state then return end
    if phase == "command" then Sturdy.refresh(state) end
    local frames = still(state.turn, #(Ui.log() or {}))
    -- A line that lingers hides from the engine's player that the next waits.
    if phase == "shift_prompt" and frames > Battles.WAITING and frames % 60 == 0 then U.tap(game, "b") end
    if phase == "pokedex_reg" and frames % 60 == 59 then U.tap(game, "a") end
    if frames == Battles.STILL then error(where(state, phase, Ui), 0) end
  end
end

-- `seen(record)` is told of each battle, once it ends.
function Battles.install(S, U, seen)
  local fight = S.fight
  function S.fight(game, opts)
    opts = opts or {}
    local watch, inner, record = watcher(game, U), opts.onFrame, nil
    local function onFrame(state, phase)
      if state and not record then record = Witness.before(state, S.session().party) end
      watch(state, phase)
      if inner then return inner(state, phase) end
    end
    local result, last = fight(game, setmetatable({ onFrame = onFrame }, { __index = opts }))
    if record then seen(Witness.after(record, result)) end
    Sturdy.restore(S.session().party, require("src.core.game3.pokemon").applyStats, S.healParty)
    return result, last
  end
end

return Battles
