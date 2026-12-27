-- The WHERE tab's map: the places of a Pokemon in the region that is open, one
-- after the other, and which page of the map (Atlas.lua) has each.  Pure Lua.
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

-- The regions with a page, in the order of the pages: { id, name, page, at,
-- places, own }.  `own`: how many places are the region's.
local function regionsOf(atlas, ids)
  local out = {}
  for _, id in ipairs(ids) do
    local page = atlas:has(id)
    if page then
      out[#out + 1] = { id = id, name = atlas.pages[page].name, page = page, at = 1, places = {}, own = 0 }
    end
  end
  table.sort(out, function(a, b) return a.page < b.page end)
  return out
end

-- By page, the likeliest first in each, and the ones on no page at the end.
local function sort(places)
  table.sort(places, function(a, b)
    if a.page ~= b.page then return (a.page or math.huge) < (b.page or math.huge) end
    return a.order < b.order
  end)
end

-- Each region with its places; one of no region, as evolving, is in all.
local function share(regions, places)
  local byId = {}
  for _, region in ipairs(regions) do byId[region.id] = region end
  for _, place in ipairs(places) do
    local own = byId[place.region]
    if own then own.own = own.own + 1 end
    for _, region in ipairs(own and { own } or regions) do table.insert(region.places, place) end
  end
end

-- `ids`: the regions, the player's first, or nothing in a game with one.
-- `open`: the one to open, or nil for the player's.
function Spots.new(atlas, rows, ids, open)
  local self, places = setmetatable({ atlas = atlas }, Spots), gather(atlas, rows)
  self.regions = regionsOf(atlas, ids)
  if #self.regions > 1 then
    share(self.regions, places)
  else
    self.regions = { { id = ids[1], page = atlas:home(ids[1]), at = 1, places = places, own = #places } }
  end
  for _, region in ipairs(self.regions) do sort(region.places) end
  self.region = self.regions[1]
  if not self:go(open) then self:go(ids[1]) end
  return self
end

-- Opens the region `id`; false when it has no map.
function Spots:go(id)
  for _, region in ipairs(self.regions) do
    if region.id == id then
      self.region = region
      return true
    end
  end
  return false
end

-- Opens the region `step` away, and round; false with only one.
function Spots:turn(step)
  local count = #self.regions
  if count < 2 then return false end
  for i, region in ipairs(self.regions) do
    if region == self.region then
      self.region = self.regions[(i - 1 + step) % count + 1]
      return true
    end
  end
end

function Spots:place() return self.region.places[self.region.at] end

-- To the next place of the region, the first after the last; false with only
-- one.
function Spots:next()
  local region = self.region
  if #region.places < 2 then return false end
  region.at = region.at % #region.places + 1
  return true
end

-- The page that is open, and its places.
function Spots:open()
  local region, place = self.region, self:place()
  local number = place and (place.page or region.places[1].page) or region.page
  local out = {}
  for _, one in ipairs(region.places) do
    if one.page == number then out[#out + 1] = one end
  end
  return self.atlas.pages[number], out
end

-- The names of the other regions that have it.
function Spots:elsewhere()
  local out = {}
  for _, region in ipairs(self.regions) do
    if region ~= self.region and region.own > 0 then out[#out + 1] = region.name end
  end
  return out
end

-- What to say over a map with nothing on it; nil when there is something.
function Spots:empty()
  local region = self.region
  if region.own == 0 and #self:elsewhere() > 0 then return "NOT IN " .. region.name end
  if #region.places == 0 then return "NOT IN THIS GAME" end
  if region.places[1].page then return nil end
  for _, place in ipairs(region.places) do
    if place.rows[1].share then return "NOT ON THE MAP" end
  end
  return "NOT FOUND IN THE WILD"
end

return Spots
