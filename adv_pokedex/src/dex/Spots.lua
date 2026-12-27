-- The WHERE tab's map: the places of a Pokemon, one after the other, and
-- which page of the map (Atlas.lua) has each.  Pure Lua.
local Spots = {}
Spots.__index = Spots

-- How many of a place's ways are drawn.
local WAYS = 3

local WATER = { water = true, old = true, good = true, super = true }

-- What colours a place's squares: "water", "land", or "special" for a gift,
-- a swap or one that waits there.
local function kindOf(row)
  if WATER[row.icon] then return "water" end
  return row.share and "land" or "special"
end

-- A place for each name: its rows, the best first.
local function gather(atlas, rows)
  local out, byKey = {}, {}
  for _, row in ipairs(rows) do
    local key = row.name .. "/" .. (row.region or "")
    local place = byKey[key]
    if not place then
      local page, squares = atlas:find(row.region, row.name)
      place = { name = row.name, region = row.region, page = page, squares = squares or {}, kind = kindOf(row),
        rows = {}, ways = {}, order = #out + 1 }
      byKey[key], out[#out + 1] = place, place
    end
    table.insert(place.rows, row)
    if #place.ways < WAYS and not place.ways[row.icon] then
      place.ways[#place.ways + 1], place.ways[row.icon] = row.icon, true
    end
  end
  return out
end

-- `regions`: their ids, the player's first, or nothing in a game with one.
-- The places go by region and by page, the likeliest first in each, and the
-- ones on no page at the end.
function Spots.new(atlas, rows, regions)
  local rank, last = {}, #regions + 1
  for i, id in ipairs(regions) do rank[id] = i end
  local places = gather(atlas, rows)
  local function placed(place) return place.page and (rank[place.region] or last) or last + 1 end
  table.sort(places, function(a, b)
    local first, second = placed(a), placed(b)
    if first ~= second then return first < second end
    if a.page ~= b.page then return (a.page or 0) < (b.page or 0) end
    return a.order < b.order
  end)
  return setmetatable({ atlas = atlas, places = places, at = 1, home = atlas:home(regions[1]) }, Spots)
end

function Spots:place() return self.places[self.at] end

-- To the next place, the first after the last; false with only one.
function Spots:next()
  if #self.places < 2 then return false end
  self.at = self.at % #self.places + 1
  return true
end

-- The page that is open, and its places.
function Spots:open()
  local place = self:place()
  local number = place and place.page or self.places[1] and self.places[1].page or self.home
  local out = {}
  for _, one in ipairs(self.places) do
    if one.page == number then out[#out + 1] = one end
  end
  return self.atlas.pages[number], out
end

-- What to say over a map with nothing on it; nil when there is something.
function Spots:empty()
  if #self.places == 0 then return "NOT IN THIS GAME" end
  if self.places[1].page then return nil end
  for _, place in ipairs(self.places) do
    if place.rows[1].share then return "NOT ON THE MAP" end
  end
  return "NOT FOUND IN THE WILD"
end

return Spots
