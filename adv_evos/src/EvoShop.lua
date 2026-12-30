-- With TRADE EVOS on, the region's department store sells what evolutions
-- ask for, at the game's own prices: the clerk of the vitamins, on Lilycove's
-- 3rd floor, Celadon's 5th and Goldenrod's 4th.
local EvoShop = {}

-- Found by what it sells, because the lists have a different address in each
-- game: HP Up, Protein, Iron, Carbos, Calcium and Zinc.
local VITAMINS = { 63, 64, 65, 66, 67, 70 }

-- King's Rock, Metal Coat, Dragon Scale, Up-Grade, Deep Sea Tooth and Scale;
-- then the Sun, Moon, Fire, Thunder, Water and Leaf Stones.
EvoShop.ITEMS = { 187, 199, 201, 218, 192, 193, 93, 94, 95, 96, 97, 98 }

-- The game gives the Moon Stone no price (it would be free), so it takes the
-- other stones'.
EvoShop.MOON_STONE = { price = 2100 }

-- Celadon's 4th floor already sells these.
local SOLD_IN_KANTO = { [95] = true, [96] = true, [97] = true, [98] = true }

-- What a clerk who sells only stones has: "A Tale Across the Sea" puts one in
-- Lilycove's store and one in Goldenrod's.
local STONES = { [93] = true, [94] = true, [95] = true, [96] = true, [97] = true, [98] = true }

local function isVitamins(items)
  if #items < #VITAMINS then return false end
  local sold = {}
  for _, id in ipairs(items) do sold[tonumber(id) or 0] = true end
  for _, id in ipairs(VITAMINS) do if not sold[id] then return false end end
  return true
end

-- A shop of decorations numbers them as the game does its items: its posters
-- would pass for vitamins.
local function isDecor(entry)
  return entry ~= nil and tostring(entry.martType):find("^DECOR") ~= nil
end

-- `items` with the evolution ones after them, but those of `elsewhere`.
function EvoShop.extend(items, elsewhere)
  local out, sold = {}, {}
  for i, id in ipairs(items) do out[i], sold[id] = id, true end
  for _, id in ipairs(EvoShop.ITEMS) do
    if not sold[id] and not (elsewhere and elsewhere[id]) then out[#out + 1] = id end
  end
  return out
end

-- The id of the region of the map; Johto is of no game, so its maps have no row.
local function regionId(engine)
  local region = engine.regions.of(engine.Map.current)
  return region and region.id or engine.regions.drawn("johto") and "johto" or nil
end

-- What another clerk of the region already sells.
local function elsewhere(engine)
  local region = regionId(engine)
  if engine.hasStoneClerk(region) then return STONES end
  return region == "kanto" and SOLD_IN_KANTO or nil
end

-- `engine`: Map, Marts, `regions` (shared/Regions.lua) and `hasStoneClerk(id)`,
-- whether somebody sells only stones in that region.
function EvoShop.install(engine, enabled)
  local itemsFor = engine.Marts.itemsFor
  function engine.Marts.itemsFor(key)
    local items, entry = itemsFor(key)
    if not items or isDecor(entry) or not enabled() or not isVitamins(items) then return items, entry end
    return EvoShop.extend(items, elsewhere(engine)), entry
  end
end

return EvoShop
