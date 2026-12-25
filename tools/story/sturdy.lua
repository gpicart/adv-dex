-- The sturdy team: the bot's Pokemon do not faint and long battles are cut
-- short, so the story is covered whatever the difficulty.
--
-- Not by raising their levels: with LEVEL SCALING the trainers rise with them.
local Sturdy = { HP = 999, PP = 5, LONG = 4 }
Sturdy.__index = Sturdy

function Sturdy.new(S) return setmetatable({ S = S }, Sturdy) end

-- A trainer's team, and who is on the field: a wild one is only there.
local function foes(state)
  local out = {}
  for _, foe in ipairs(state.foeParty or {}) do out[#out + 1] = foe end
  for _, place in ipairs({ 1, 3 }) do
    local battler = state.battlers and state.battlers[place]
    if battler and battler.mon then out[#out + 1] = battler.mon end
  end
  return out
end

-- Called when the player is asked for a command.
function Sturdy.refresh(state)
  for _, mon in ipairs(state.playerParty or {}) do
    mon.maxHp, mon.hp, mon.status = Sturdy.HP, Sturdy.HP, nil
    for slot, pp in ipairs(mon.pp or {}) do mon.pp[slot] = math.max(pp, Sturdy.PP) end
  end
  if (state.turn or 0) <= Sturdy.LONG then return end
  for _, foe in ipairs(foes(state)) do
    if (tonumber(foe.hp) or 0) > 1 then foe.hp = 1 end
  end
end

-- After the battle: their real stats again, and healed.
function Sturdy.restore(party, applyStats, heal)
  for _, mon in ipairs(party) do applyStats(mon) end
  heal()
end

function Sturdy:frame(state, phase) -- luacheck: ignore 212/self
  if phase == "command" then Sturdy.refresh(state) end
end

function Sturdy:after()
  Sturdy.restore(self.S.session().party, require("src.core.game3.pokemon").applyStats, self.S.healParty)
end

-- The team the route has for a part.
function Sturdy:enter(part)
  self.S.session().party = {}
  for _, row in ipairs(part.team) do
    local moves = {}
    for i = 3, #row do moves[#moves + 1] = "MOVE_" .. row[i] end
    self.S.giveMon("SPECIES_" .. row[1], row[2], moves)
  end
end

return Sturdy
