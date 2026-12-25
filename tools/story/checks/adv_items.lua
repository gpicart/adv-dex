-- The second clerk of the town marts: there from the third badge on.
local Shop = require("tools.story.shop")
local Items = { FROM = 3, LEFTOVERS = 200 }

function Items.visit(t, _, badges)
  local map = t.places.marts[badges]
  if not map then return end
  if badges < Items.FROM then
    t:go(map, Shop.clerk(map).x + 2, 5, "up")
    local clerks = require("src.core.game3.objects").runtimeByMap[map] or {}
    return t:check(#clerks == 0, ("%s with %d badges: no second clerk yet"):format(map, badges))
  end
  local items = Shop.items(t, map, 1)
  t:check(Shop.sells(items, Items.LEFTOVERS), ("%s: the second clerk sells %d items, Leftovers too"):format(
    map, #(items or {})))
end

return Items
