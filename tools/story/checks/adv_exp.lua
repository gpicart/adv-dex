-- LEVEL CAP goes by the badges in hand, and a battle pays nothing above it.
local Exp = {}

-- The aces of the leaders and the champion, by badges held.
local KANTO = { 14, 21, 24, 29, 43, 43, 47, 50, 63 }
local HOENN = { 15, 18, 23, 28, 31, 33, 42, 43, 58 }
Exp.CAPS = { emerald = { 15, 19, 24, 29, 31, 33, 42, 46, 58 }, ruby = HOENN, sapphire = HOENN, firered = KANTO,
  leafgreen = KANTO }

function Exp.stop(t, own)
  if own.option("levelCap") ~= "on" then
    return t:check(own.levelCap() == nil, "no cap with LEVEL CAP off")
  end
  local due = not t:champion() and Exp.CAPS[t.places.version][t:badges() + 1] or nil
  local cap = own.levelCap()
  t:check(cap == due, ("the cap with %d badges is %s, %s due"):format(t:badges(), tostring(cap), tostring(due)))
  Exp.battles(t, cap)
end

-- The badge of a stop may come after its battles: only those already above
-- the new cap count.
function Exp.battles(t, cap)
  if not cap then return end
  for _, battle in ipairs(t.battles) do
    for _, row in ipairs(battle.team) do
      if row.level >= cap and row.expAfter ~= row.exp then
        t:check(false, ("%s at Lv %d got EXP over the cap of %d"):format(row.mon.name or "?", row.level, cap))
      end
    end
  end
end

return Exp
