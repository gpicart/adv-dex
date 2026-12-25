-- The engine's battle player, with the bot's team and a way out of the three
-- things it does not see: a line left waiting, the Pokedex page after a first
-- catch, and a battle that stands still.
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
local function watcher(game, U, team)
  local Ui = require("src.core.game3.battle.ui")
  local still = Battles.stillness()
  return function(state, phase)
    if not state then return end
    team:frame(state, phase)
    local frames = still(state.turn, #(Ui.log() or {}))
    -- A line that lingers hides from the engine's player that the next waits.
    if phase == "shift_prompt" and frames > Battles.WAITING and frames % 60 == 0 then U.tap(game, "b") end
    if phase == "pokedex_reg" and frames % 60 == 59 then U.tap(game, "a") end
    if frames == Battles.STILL then error(where(state, phase, Ui), 0) end
  end
end

-- Answers `wakeUp(game)`: waits for the player to be on its feet after losing.
-- The game takes it to the Center some frames after the battle, which would
-- fall on whatever save was read meanwhile; and Kanto shows that on a screen
-- the engine's helper does not know.
local function waker(S, U)
  local Field, Rush = require("src.core.game3.field"), require("src.ui.game3.whiteout_rush")
  local respawn, times, woken = Field.respawnAtHeal, 0, 0
  function Field.respawnAtHeal(...)
    times = times + 1
    return respawn(...)
  end
  return function(game)
    for _ = 1, 600 do
      if times > woken and not Rush.isActive() then break end
      if Rush.isActive() then U.tap(game, "a") end
      U.wait(8)
    end
    assert(times > woken, "nothing took the player to a Center after losing")
    woken = times
    S.settle(game)
  end
end

-- `seen(record)` is told of each battle, once it ends.  One that the team
-- lost (`team.lost`) cuts the stop short, once the game has it on its feet.
function Battles.install(S, U, team, seen)
  local fight, wakeUp = S.fight, waker(S, U)
  function S.fight(game, opts)
    opts = opts or {}
    local watch, inner, record = watcher(game, U, team), opts.onFrame, nil
    local function onFrame(state, phase)
      if state and not record then record = Witness.before(state, S.session().party) end
      watch(state, phase)
      if inner then return inner(state, phase) end
    end
    local result, last = fight(game, setmetatable({ onFrame = onFrame }, { __index = opts }))
    if record then seen(Witness.after(record, result)) end
    team:after(record)
    if team.lost then
      wakeUp(game)
      error("lost a battle", 0)
    end
    return result, last
  end
end

return Battles
