-- Who goes first against foes already met: a player who lost to them knows.
local Order = {}

-- `hit(attacker, defender)` is the best multiplier of the attacker's moves.
function Order.score(mon, foes, hit)
  local score = 0
  for _, foe in ipairs(foes) do score = score + hit(mon, foe) - hit(foe, mon) end
  return score
end

function Order.sort(team, foes, hit)
  local place, score = {}, {}
  for i, mon in ipairs(team) do place[mon], score[mon] = i, Order.score(mon, foes, hit) end
  table.sort(team, function(a, b)
    if score[a] ~= score[b] then return score[a] > score[b] end
    return place[a] < place[b]
  end)
end

return Order
