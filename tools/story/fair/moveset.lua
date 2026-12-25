-- The moves of the fair team: its machines, and the best it learns by level.
local Moveset = { SLOTS = 4 }

-- Moves the engine's battle player, which looks at power alone, would misuse.
Moveset.AVOID = { "SELF_DESTRUCT", "EXPLOSION", "HYPER_BEAM", "BLAST_BURN", "DREAM_EATER", "FOCUS_PUNCH", "SNORE",
  "FAKE_OUT", "SOLAR_BEAM", "SKY_ATTACK", "SKULL_BASH", "RAZOR_WIND", "FUTURE_SIGHT", "DOOM_DESIRE", "SPIT_UP" }
local GROUND, SPECIAL = 4, 9 -- no Ground moves: it goes on using them against those who float

-- What a move is worth to a Pokemon.
function Moveset.value(move, mon)
  local power = tonumber(move.power) or 0
  if power <= 1 or move.type == GROUND then return 0 end
  local accuracy = tonumber(move.accuracy) or 0
  local own = (move.type == mon.types[1] or move.type == mon.types[2]) and 1.5 or 1
  return power * (accuracy > 0 and accuracy or 100) * own * (move.type < SPECIAL and mon.atk or mon.spa)
end

local function sorted(known, mon)
  local out = {}
  for _, move in ipairs(known) do
    local value = Moveset.value(move, mon)
    if value > 0 then out[#out + 1] = { id = move.id, type = move.type, value = value } end
  end
  table.sort(out, function(a, b) return a.value > b.value or (a.value == b.value and a.id < b.id) end)
  return out
end

-- `known` is what it can have learnt ({id, power, type, accuracy}) and `taught`
-- its machines' moves, which always stay.  One of each type first, then the
-- strongest left.  Empty when it knows nothing that hurts.
function Moveset.pick(known, taught, mon)
  local out, types, chosen = {}, {}, {}
  local function take(move)
    if #out >= Moveset.SLOTS or chosen[move.id] then return end
    out[#out + 1], chosen[move.id], types[move.type] = move.id, true, true
  end
  for _, move in ipairs(taught) do take(move) end
  local best = sorted(known, mon)
  for _, move in ipairs(best) do
    if not types[move.type] then take(move) end
  end
  for _, move in ipairs(best) do take(move) end
  return out
end

return Moveset
