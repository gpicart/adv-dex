-- The town mart of the last badge, as a customer: walks in, talks, reads
-- what is sold and leaves.
local Shop = {}

local function menu() return require("src.ui.game3.shop_menu") end

-- Where the game's clerk stands: behind the counter, facing right.
function Shop.clerk(map)
  local events = require("src.core.game3.scripting.space").bundle.events[map]
  for _, object in ipairs(events and events.objects or {}) do
    if object.y == 3 and (object.x == 1 or object.x == 2) then return object end
  end
end

-- What the clerk `up` cells above the game's own sells; nil if no shop opens.
function Shop.items(t, map, up)
  local clerk = assert(Shop.clerk(map), "no clerk in " .. map)
  t:go(map, clerk.x + 2, clerk.y - up, "left")
  t:pressUntil("a", function() return menu().open end)
  local items = menu().open and menu()._items
  for _ = 1, 25 do
    if menu().open then menu().close() end
    t:press("b")
  end
  return items
end

function Shop.sells(items, wanted)
  for _, id in ipairs(items or {}) do if tonumber(id) == wanted then return true end end
  return false
end

return Shop
