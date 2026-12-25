-- The clock of the sky goes on while the game is played.
local Day = {}

function Day.stop(t, own)
  local now = (own.hour() or 0) * 60 + (own.minute() or 0)
  local before = t.lastMinute
  t.lastMinute = now
  -- On REAL it follows the computer's clock, which a run holds still.
  if not before or own.length() == "real" then return end
  t:check(now ~= before, ("the clock went from %d:%02d to %d:%02d"):format(
    math.floor(before / 60), before % 60, math.floor(now / 60), now % 60))
end

return Day
