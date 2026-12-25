-- The guests of a map: the species WILD adds to it (docs/dev/dex-plan.md,
-- "Wild Pokemon").  Pure Lua: turns the lines of src/guests/ into slots like
-- the game's, with the game's own odds.
local Guests = {}

-- "SPECIES share lowest-highest, ..." as { name, share, min, max } rows.
function Guests.parse(line)
  local out = {}
  for name, share, min, max in (line or ""):gmatch("([%w_]+) (%d+) (%d+)%-(%d+)") do
    out[#out + 1] = { name = name, share = tonumber(share), min = tonumber(min), max = tonumber(max) }
  end
  return out
end

-- The free slot whose odds are nearest to `share`.
local function nearest(odds, taken, share)
  local best
  for i = 1, #odds do
    if not taken[i] and (not best or math.abs(odds[i] - share) < math.abs(odds[best] - share)) then best = i end
  end
  return best
end

-- Each choice takes the slot nearest to its share.
local function placeChoices(slots, odds, choices)
  for _, row in ipairs(choices) do
    local i = nearest(odds, slots, row.share)
    if i then slots[i] = row end
  end
end

-- What each of `rows` should add up to in the slots still free.
local function targets(slots, odds, rows)
  local free, sum, out = 0, 0, {}
  for i = 1, #odds do if not slots[i] then free = free + odds[i] end end
  for _, row in ipairs(rows) do sum = sum + row.share end
  for _, row in ipairs(rows) do out[row] = free * row.share / sum end
  return out
end

-- Every row gets a slot: one left out takes the rarest slot of a row that
-- has more than one.
local function leaveNoneOut(slots, odds, rows, count)
  for _, row in ipairs(rows) do
    if not count[row] then
      for i = #odds, 1, -1 do
        local owner = slots[i]
        if count[owner] and count[owner] > 1 then
          count[owner], count[row], slots[i] = count[owner] - 1, 1, row
          break
        end
      end
    end
  end
end

-- The free slots, the likeliest first, each to the row furthest from its share.
local function placeGuests(slots, odds, rows)
  local left, count = targets(slots, odds, rows), {}
  for i = 1, #odds do
    if not slots[i] then
      local best = rows[1]
      for _, row in ipairs(rows) do if left[row] > left[best] then best = row end end
      slots[i], left[best], count[best] = best, left[best] - odds[i], (count[best] or 0) + 1
    end
  end
  leaveNoneOut(slots, odds, rows, count)
end

-- The guest slots of one area: `guests` and `choices` are parsed rows, with
-- `species` set.  A slot neither fills is nil: the game's own stays there, as
-- it does where the row is `away` (the others keep the odds they have with it).
-- Nil when there is nobody to place.
function Guests.slots(area, guests, choices)
  if #guests + #choices == 0 then return nil end
  local slots, out = {}, {}
  placeChoices(slots, area.odds, choices)
  if #guests > 0 then placeGuests(slots, area.odds, guests) end
  for i, row in pairs(slots) do
    if not row.away then out[i] = { species = row.species, minLevel = row.min, maxLevel = row.max } end
  end
  return next(out) and out or nil
end

return Guests
