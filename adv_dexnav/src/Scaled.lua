-- The map's Pokemon as WILD SCALING (Advance Scaling) makes them: it raises
-- a wild one when its battle starts, and may evolve it, so a MAREEP of the
-- game's table fights as a FLAAFFY.  The DexNav shows who fights, and keeps
-- the one that lives there as its base.  Pure Lua.
local Scaled = {}

local HOURS = { "morning", "day", "night" }

-- Adds to `found` the part of `row` that fights as `out.species`: `part` of
-- it (0 to 1), rolled at `level`.
local function addRoll(found, row, level, part, out)
  local own = found.by[out.species]
  if not own then
    own = { species = out.species, share = 0, min = out.level, max = out.level, guest = row.guest,
      side = row.side, rolls = {}, from = {} }
    found.by[out.species], found.list[#found.list + 1] = own, own
  end
  local share = row.share * part
  own.share = own.share + share
  own.min, own.max = math.min(own.min, out.level), math.max(own.max, out.level)
  own.guest = own.guest and row.guest
  own.rolls[#own.rolls + 1] = { species = row.species, level = level, weight = share }
  own.from[row.species] = (own.from[row.species] or 0) + share
  for _, hour in ipairs(HOURS) do
    if row[hour] then own[hour] = (own[hour] or 0) + row[hour] * part end
  end
end

-- Every level of every slot of `row`, each as likely as the others of its slot.
local function addRow(found, row, raise)
  local total = 0
  for _, slot in ipairs(row.slots) do total = total + slot.odds end
  for _, slot in ipairs(row.slots) do
    local levels = slot.max - slot.min + 1
    for level = slot.min, slot.max do
      local species, raised = raise(row.species, level)
      addRoll(found, row, level, slot.odds / total / levels, { species = species, level = raised })
    end
  end
end

-- The species that gives a row the most of its share, but for `except`.
local function mostOf(from, except)
  local best
  for species, share in pairs(from) do
    if species ~= except and (not best or share > from[best] or share == from[best] and species < best) then
      best = species
    end
  end
  return best
end

-- `ways` as Ways.of gives them, with who fights in place of who was rolled.
-- `raise(species, level)` answers both as the battle has them; nil leaves the
-- ways alone.  The new rows also have
--   lives   the species of the table most of them are, the chain's;
--   base    the one they evolved from, nil when none did;
--   rolls   { species, level, weight }, what the game rolls for them.
function Scaled.ways(ways, raise, byShare)
  if not raise then return ways end
  local out = {}
  for i, way in ipairs(ways) do
    local found = { by = {}, list = {} }
    for _, row in ipairs(way.rows) do addRow(found, row, raise) end
    for _, row in ipairs(found.list) do
      row.lives, row.base = mostOf(row.from), mostOf(row.from, row.species)
    end
    table.sort(found.list, byShare)
    out[i] = { key = way.key, label = way.label, rows = found.list }
  end
  return out
end

return Scaled
