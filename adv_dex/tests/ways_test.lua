-- The DexNav's data (src/nav/Ways.lua): run from the repository's root with
-- luajit adv_dex/tests/ways_test.lua.
package.path = "./?.lua;" .. package.path
local Ways = require("adv_dex.src.nav.Ways")
local Guests = require("adv_dex.src.Guests")
local t = require("adv_dex.tests.kit").new()
local check = t.check

local function slots(count, fn)
  local out = {}
  for i = 1, count do
    local species, min, max = fn(i)
    out[i] = { species = species, minLevel = min, maxLevel = max }
  end
  return { slots = out }
end
local header = {
  land = slots(12, function(i) return i <= 2 and 10 or 11, i, i + 2 end),
  fishing = slots(10, function(i) return i == 1 and 129 or 118, 5, 10 end),
}
local function near(a, b) return math.abs(a - b) < 1e-6 end

local ways = Ways.of(header, nil, Guests.AREAS, 4)
check(#ways == 4 and ways[1].key == "land" and ways[2].key == "old" and ways[4].label == "SUPER ROD",
  "a line per way there is, in order")
local grass = ways[1].rows
check(#grass == 2 and grass[1].species == 11 and near(grass[1].share, 60) and near(grass[2].share, 40),
  "shares add up, the likeliest first")
check(grass[2].min == 1 and grass[2].max == 4 and grass[1].max == 14, "levels of all its slots")
check(ways[2].rows[1].species == 129 and near(ways[2].rows[1].share, 70), "each rod has its own slots")

local mine = { land = slots(12, function(i) return i <= 2 and 10 or 43, 7, 30 end).slots }
ways = Ways.of(header, mine, Guests.AREAS, 4)
local by, sum = {}, 0
for _, row in ipairs(ways[1].rows) do by[row.species], sum = row, sum + row.share end
check(near(sum, 100), "with guests it is still 100")
check(near(by[43].share, 15) and by[43].guest, "a guest: a quarter of its slots")
check(near(by[10].share, 40) and not by[10].guest, "the game's own in a guest's slot is no guest")
check(by[11].max == 14 and by[10].max == 30, "levels take the guests' slots in")
check(near(ways[2].rows[1].share, 70), "a way without guests is the game's")

check(#Ways.meeting(ways, 118) == 3 and Ways.meeting(ways, 118)[1].way.key == "old", "every way of meeting one")
local own, all = Ways.count(ways, function(species) return species == 129 end)
check(own == 1 and all == 5, "a species counts once")
check(#Ways.of(nil, nil, Guests.AREAS, 4) == 0, "a map with no wild Pokemon")

t.finish()
