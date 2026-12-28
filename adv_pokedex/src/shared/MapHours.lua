-- The maps whose wild Pokemon change with the hour by lists of their own, as
-- Johto's in "A Tale Across the Sea": its `exports.wildHours(mapId)` is nil,
-- or { now = "morning", parts = { "morning", "day", "night" }, tables = {
-- [part] = the encounter table of that part } }.  A map with the same table
-- in the morning and by day has only "day" and "night".
local MapHours = {}

-- A Pokemon is of a part of the day when it comes out this many times more.
local MORE = 2
local HALVES = { "day", "night" }

-- `find()` answers that mod's exports, or nil.
function MapHours.new(find)
  local hours = {}
  function hours.of(mapId)
    local sea = find()
    return sea and sea.wildHours and sea.wildHours(mapId) or nil
  end
  return hours
end

-- For `mod`.
function MapHours.forMod(mod)
  return MapHours.new(function()
    local sea = mod.find("adv_across_the_sea")
    return sea and sea.exports
  end)
end

-- The part a Pokemon is of by its shares, nil when it comes at any hour.
local function sideOf(shares)
  local day, night = shares.day or 0, shares.night or 0
  local morning = shares.morning or day
  if night >= MORE * math.max(morning, day) then return "night" end
  if morning >= MORE * math.max(day, night) then return "morning" end
  if math.max(morning, day) >= MORE * night then return "day" end
end

-- Everybody's shares by the part, as { [way's key] = { [species] = { day = ..,
-- night = .. } } }.  `waysOf(table)` is Ways.of for the map.
local function sharesOf(lists, waysOf)
  local out = {}
  for _, part in ipairs(lists.parts) do
    for _, way in ipairs(waysOf(lists.tables[part])) do
      out[way.key] = out[way.key] or {}
      for _, row in ipairs(way.rows) do
        out[way.key][row.species] = out[way.key][row.species] or {}
        out[way.key][row.species][part] = row.share
      end
    end
  end
  return out
end

-- Writes on a row its share at each part and the part it is of.
local function mark(row, lists, shares)
  for _, part in ipairs(lists.parts) do row[part] = shares[part] or 0 end
  row.side = sideOf(shares)
end

-- The map's ways at `part`, each row with its `side` and its share at every
-- part.
function MapHours.ways(lists, part, waysOf)
  local ways, shares = waysOf(lists.tables[part]), sharesOf(lists, waysOf)
  for _, way in ipairs(ways) do
    for _, row in ipairs(way.rows) do mark(row, lists, shares[way.key][row.species]) end
  end
  return ways
end

-- Adds `row` to a way of the whole day: the widest levels and the best share.
local function join(way, row)
  local own = way.by[row.species]
  if not own then
    own = { species = row.species, share = 0, min = row.min, max = row.max, guest = row.guest }
    way.by[row.species], way.rows[#way.rows + 1] = own, own
  end
  own.share = math.max(own.share, row.share)
  own.min, own.max = math.min(own.min, row.min), math.max(own.max, row.max)
end

local function markHalves(ways, shares)
  for _, way in ipairs(ways) do
    way.by = nil
    for _, row in ipairs(way.rows) do
      local own = shares[way.key][row.species]
      mark(row, { parts = HALVES }, { day = math.max(own.morning or 0, own.day or 0), night = own.night })
    end
  end
end

-- The ways of the whole day, with whoever comes at any part.  Their `day` is
-- the better of the morning and the day, for who tells only two halves.
function MapHours.whole(lists, waysOf)
  local out, byKey = {}, {}
  for _, part in ipairs(lists.parts) do
    for _, way in ipairs(MapHours.ways(lists, part, waysOf)) do
      local own = byKey[way.key]
      if not own then
        own = { key = way.key, label = way.label, rows = {}, by = {} }
        byKey[way.key], out[#out + 1] = own, own
      end
      for _, row in ipairs(way.rows) do join(own, row) end
    end
  end
  markHalves(out, sharesOf(lists, waysOf))
  return out
end

return MapHours
