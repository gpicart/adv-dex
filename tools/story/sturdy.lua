-- The sturdy team: the bot's Pokemon do not faint and long battles are cut
-- short, so the story is covered whatever the difficulty.
--
-- Not by raising their levels: with LEVEL SCALING the trainers rise with them.
local Sturdy = { HP = 999, PP = 5, LONG = 4 }

-- Called when the player is asked for a command.
function Sturdy.refresh(state)
  for _, mon in ipairs(state.playerParty or {}) do
    mon.maxHp, mon.hp, mon.status = Sturdy.HP, Sturdy.HP, nil
    for slot, pp in ipairs(mon.pp or {}) do mon.pp[slot] = math.max(pp, Sturdy.PP) end
  end
  if (state.turn or 0) <= Sturdy.LONG then return end
  for _, foe in ipairs(state.foeParty or {}) do
    if (tonumber(foe.hp) or 0) > 1 then foe.hp = 1 end
  end
end

-- After the battle: their real stats again, and healed.
function Sturdy.restore(party, applyStats, heal)
  for _, mon in ipairs(party) do applyStats(mon) end
  heal()
end

return Sturdy
