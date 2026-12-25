-- The experience of a battle, shared as a player who trains the whole team:
-- what all of them won goes to the lowest, a level at a time.  So nobody ends
-- above the level the game itself allowed.
local Exp = { MAX = 100 }

local function lowest(team)
  local low
  for _, mon in ipairs(team) do
    if not mon.isEgg and mon.level < Exp.MAX and (not low or mon.level < low.level) then low = mon end
  end
  return low
end

-- `won` is spent on `team`; `expFor(mon, level)` is what a level starts at.
function Exp.share(team, won, expFor)
  while won > 0 do
    local mon = lowest(team)
    if not mon then return end
    local spent = math.min(won, math.max(0, expFor(mon, mon.level + 1) - mon.exp))
    mon.exp, won = mon.exp + spent, won - spent
    if mon.exp < expFor(mon, mon.level + 1) then return end
    mon.level = mon.level + 1
  end
end

-- Takes back what a battle gave: the rows are Witness's, and hold how each
-- one stood before it.  Answers how much it was.
function Exp.collect(rows)
  local won = 0
  for _, row in ipairs(rows) do
    won = won + math.max(0, row.mon.exp - row.exp)
    row.mon.exp, row.mon.level = row.exp, row.level
  end
  return won
end

return Exp
