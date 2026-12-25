-- The bosses' teams: the game's on NORMAL, six with something to hold on ULTRA.
local Difficulty = {}

-- Battles that keep the game's count on ULTRA too, on purpose: Wally's lone
-- Ralts (WALLY_2 in Ruby and Sapphire), and Maxie with Tabitha against you and Steven.
local AS_THE_GAME = { "TRAINER_WALLY_MAUVILLE", "TRAINER_WALLY_2", "TRAINER_MAXIE_MOSSDEEP",
  "TRAINER_TABITHA_MOSSDEEP" }

local function asTheGame(t, trainer)
  for _, name in ipairs(AS_THE_GAME) do
    if t.S.C():id("trainers", name) == trainer then return true end
  end
  return false
end

local function holding(foes)
  local n = 0
  for _, mon in ipairs(foes) do if mon.item > 0 then n = n + 1 end end
  return n
end

local function checkBoss(t, mode, battle, native)
  local count = #battle.foes
  local name = "boss " .. battle.trainer
  if mode == "normal" or asTheGame(t, battle.trainer) then
    return t:check(count == native, ("%s, the game's team: %d Pokemon, %d due"):format(name, count, native))
  end
  t:check(count >= native, ("%s: %d Pokemon, the game's %d"):format(name, count, native))
  if mode ~= "ultra" then return end
  t:check(count == 6, ("%s on ULTRA: %d Pokemon, 6 due"):format(name, count))
  t:check(holding(battle.foes) == count, ("%s on ULTRA: %d of %d hold something"):format(
    name, holding(battle.foes), count))
end

function Difficulty.stop(t, own)
  local bosses, mode = own.bosses(), own.option("difficulty")
  local Trainers = require("src.core.game3.scripting.trainers")
  for _, battle in ipairs(t.battles) do
    local row = battle.trainer and not battle.second and Trainers.get(battle.trainer)
    if row and bosses:isBoss(battle.trainer, row.class or row.trainerClass) then
      checkBoss(t, mode, battle, #row.party)
    end
  end
end

return Difficulty
