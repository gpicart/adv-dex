-- The fair team's table: how it stood at each badge, and what it took.
local Levels = {}

-- One entry a badge count: the row where it was reached, and the sums since
-- the one before.  What was played after the last badge is the League's.
function Levels.byBadge(rows)
  local out, now = {}, { losses = 0, trained = 0, sturdy = {}, foe = 0 }
  local badges, team = 0, nil
  local function close(label)
    now.badge, now.team = label, team
    out[#out + 1] = now
    now = { losses = 0, trained = 0, sturdy = {}, foe = 0 }
  end
  for i, row in ipairs(rows) do
    now.losses, now.trained = now.losses + #(row.lost or {}), now.trained + (row.trained or 0)
    team = row.team or team -- none once the credits end
    now.foe = math.max(now.foe, row.foe or 0)
    if row.sturdy == 1 then now.sturdy[#now.sturdy + 1] = row.id end
    if (row.badges or 0) > badges then
      badges = row.badges
      close(tostring(badges))
    elseif i == #rows then
      close("after " .. badges)
    end
  end
  return out
end

-- As lines of the report; none for a team that is not the fair one.
function Levels.table(rows)
  if not (rows[1] and rows[1].team) then return {} end
  local out = { "", "## Levels", "", "| Badges | Team | Highest foe | Battles lost | Levels trained | Not won |",
    "| --- | --- | --- | --- | --- | --- |" }
  for _, at in ipairs(Levels.byBadge(rows)) do
    out[#out + 1] = ("| %s | %s | %d | %d | %d | %s |"):format(at.badge, at.team or "-", at.foe, at.losses, at.trained,
      #at.sturdy > 0 and table.concat(at.sturdy, ", ") or "-")
  end
  return out
end

return Levels
