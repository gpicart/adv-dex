-- Writes down each battle as it starts and what it left, for the checks.
local Witness = {}

-- Average level of the three highest: what LEVEL SCALING goes by.
function Witness.reference(party)
  local levels = {}
  for _, mon in ipairs(party) do
    if not mon.isEgg then levels[#levels + 1] = tonumber(mon.level) end
  end
  table.sort(levels, function(a, b) return a > b end)
  local count, sum = math.min(3, #levels), 0
  for i = 1, count do sum = sum + levels[i] end
  return count > 0 and math.floor(sum / count) or 0
end

local function foes(state)
  local out = {}
  for i, mon in ipairs(state.foeParty or {}) do
    out[i] = { species = mon.species, level = tonumber(mon.level), item = tonumber(mon.heldItem or mon.item) or 0 }
  end
  return out
end

function Witness.before(state, party)
  local record = { trainer = tonumber(state.trainerId), second = tonumber(state.trainerIdB), foes = foes(state),
    reference = Witness.reference(party), team = {} }
  for i, mon in ipairs(party) do record.team[i] = { mon = mon, level = mon.level, exp = mon.exp } end
  return record
end

function Witness.after(record, result)
  record.result = result
  for _, row in ipairs(record.team) do row.expAfter = row.mon.exp end
  return record
end

function Witness.top(list)
  local top = 0
  for _, mon in ipairs(list or {}) do top = math.max(top, tonumber(mon.level) or 0) end
  return top
end

return Witness
