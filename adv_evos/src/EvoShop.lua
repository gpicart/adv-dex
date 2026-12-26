-- With TRADE EVOS on, the region's department store sells what evolutions
-- ask for, at the game's own prices: the clerk of the vitamins, on Lilycove's
-- 3rd floor and Celadon's 5th.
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

local function isVitamins(items)
  if #items < #VITAMINS then return false end
  local sold = {}
  for _, id in ipairs(items) do sold[tonumber(id) or 0] = true end
  for _, id in ipairs(VITAMINS) do if not sold[id] then return false end end
  return true
end

-- `items` with the evolution ones after them.
function EvoShop.extend(items, kanto)
  local out, sold = {}, {}
  for i, id in ipairs(items) do out[i], sold[id] = id, true end
  for _, id in ipairs(EvoShop.ITEMS) do
    if not sold[id] and not (kanto and SOLD_IN_KANTO[id]) then out[#out + 1] = id end
  end
  return out
end

-- `engine`: Map, Marts and `regions` (shared/Regions.lua).
function EvoShop.install(engine, enabled)
  local itemsFor = engine.Marts.itemsFor
  function engine.Marts.itemsFor(key)
    local items, entry = itemsFor(key)
    if not items or not enabled() or not isVitamins(items) then return items, entry end
    -- None for a region that nobody says, as Johto's maps.
    local region = engine.regions.of(engine.Map.current)
    return EvoShop.extend(items, region ~= nil and region.id == "kanto"), entry
  end
end

return EvoShop
