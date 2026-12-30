-- The DexNav's data: each way of meeting wild Pokemon on a map, with who
-- comes that way, how often and at what levels.  Pure Lua, over the game's
-- encounter table of the map and WILD's guests on it (src/shared/WildLink.lua).
local Ways = {}

-- By the areas' keys (shared/Areas.lua), and the land's other two looks.
Ways.LABELS = {
  land = "GRASS", cave = "CAVE", floor = "INSIDE", water = "SURF", rocks = "ROCK SMASH",
  old = "OLD ROD", good = "GOOD ROD", super = "SUPER ROD",
}

-- Adds the slots of `area` to `found`, `weight` of them (0 to 1).
local function addSlots(found, slots, area, weight, guest)
  for i, odds in ipairs(area.odds) do
    local slot = slots[area.from + i - 1]
    if slot then
      local row = found.by[slot.species]
      if not row then
        row = { species = slot.species, share = 0, min = slot.minLevel, max = slot.maxLevel, guest = guest,
          slots = {} }
        found.by[slot.species], found.list[#found.list + 1] = row, row
      end
      row.share = row.share + odds * weight
      row.slots[#row.slots + 1] = { min = slot.minLevel, max = slot.maxLevel, odds = odds * weight }
      row.min, row.max = math.min(row.min, slot.minLevel), math.max(row.max, slot.maxLevel)
    end
  end
end

-- The likeliest first; the lower number breaks a tie.
function Ways.byShare(a, b)
  if math.abs(a.share - b.share) > 1e-6 then return a.share > b.share end
  return a.species < b.species
end

-- A map's ways as { key, label, rows = { { species, share (of 100), min, max,
-- guest, slots } ... } }, `slots` being { min, max, odds } for each it has.
--   header     the game's table for the map, nil for none;
--   guests     its guests' slots by field, nil for none;
--   areas      shared/Areas.lua;
--   guestOdds  one encounter in this many is a guest;
--   land       what the map's land is: "land", "cave" or "floor";
--   mark       marks a way's rows by the hour (WildLink.marker), or nil.
function Ways.of(header, guests, areas, guestOdds, land, mark)
  local out = {}
  for _, area in ipairs(areas) do
    local native = header and header[area.field] and header[area.field].slots
    if native and native[area.from] then
      local mine, found = guests and guests[area.field], { by = {}, list = {} }
      addSlots(found, native, area, mine and 1 - 1 / guestOdds or 1, false)
      if mine then addSlots(found, mine, area, 1 / guestOdds, true) end
      if mark then mark(area.key, found.list) end
      table.sort(found.list, Ways.byShare)
      local key = area.key == "land" and land or area.key
      out[#out + 1] = { key = key, label = Ways.LABELS[key], rows = found.list }
    end
  end
  return out
end

-- A map's land by its type (pret MAP_TYPE_*): caves are 4, buildings 8.
function Ways.landOf(mapType)
  return mapType == 4 and "cave" or mapType == 8 and "floor" or "land"
end

-- Every way of meeting `species` there, as { way, row } pairs.
function Ways.meeting(ways, species)
  local out = {}
  for _, way in ipairs(ways) do
    for _, row in ipairs(way.rows) do
      if row.species == species then out[#out + 1] = { way = way, row = row } end
    end
  end
  return out
end

-- Whether the parts of the day bring different shares.
function Ways.hourMatters(ways)
  for _, way in ipairs(ways) do
    for _, row in ipairs(way.rows) do
      local day, night, morning = row.day, row.night, row.morning or row.day
      if day and math.max(math.abs(day - night), math.abs(day - morning)) > 1e-6 then return true end
    end
  end
  return false
end

-- How many species there are, and how many of them `caught(species)`.
function Ways.count(ways, caught)
  local seen, all, own = {}, 0, 0
  for _, way in ipairs(ways) do
    for _, row in ipairs(way.rows) do
      if not seen[row.species] then
        seen[row.species], all = true, all + 1
        if caught(row.species) then own = own + 1 end
      end
    end
  end
  return own, all
end

-- A share and a row's levels, in words.
function Ways.percent(share)
  return share < 1 and "<1%" or ("%d%%"):format(math.floor(share + 0.5))
end

function Ways.levels(row)
  return row.min == row.max and "LV " .. row.min or ("LV %d-%d"):format(row.min, row.max)
end

return Ways
