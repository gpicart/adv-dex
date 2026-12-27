-- The DexNav's data (src/Ways.lua): run from the repository's root with
-- luajit adv_dexnav/tests/ways_test.lua.
package.path = "./?.lua;" .. package.path
local Ways = require("shared.Ways")
local AREAS = require("shared.Areas")
local Cursor = require("adv_dexnav.src.Cursor")
local Icons = require("shared.Icons")
local t = require("shared.tests.kit").new()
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

local ways = Ways.of(header, nil, AREAS, 4)
check(#ways == 4 and ways[1].key == "land" and ways[2].key == "old" and ways[4].label == "SUPER ROD",
  "a line per way there is, in order")
local grass = ways[1].rows
check(#grass == 2 and grass[1].species == 11 and near(grass[1].share, 60) and near(grass[2].share, 40),
  "shares add up, the likeliest first")
check(grass[2].min == 1 and grass[2].max == 4 and grass[1].max == 14, "levels of all its slots")
check(ways[2].rows[1].species == 129 and near(ways[2].rows[1].share, 70), "each rod has its own slots")

local mine = { land = slots(12, function(i) return i <= 2 and 10 or 43, 7, 30 end).slots }
ways = Ways.of(header, mine, AREAS, 4)
local by, sum = {}, 0
for _, row in ipairs(ways[1].rows) do by[row.species], sum = row, sum + row.share end
check(near(sum, 100), "with guests it is still 100")
check(near(by[43].share, 15) and by[43].guest, "a guest: a quarter of its slots")
check(near(by[10].share, 40) and not by[10].guest, "the game's own in a guest's slot is no guest")
check(by[11].max == 14 and by[10].max == 30, "levels take the guests' slots in")
check(near(ways[2].rows[1].share, 70), "a way without guests is the game's")

local marked = {}
local turned = Ways.of(header, nil, AREAS, 4, nil, function(key, list)
  marked[#marked + 1] = key
  for _, row in ipairs(list) do row.share = 100 - row.share end
end)
check(table.concat(marked, " ") == "land old good super", "the marks, a way at a time")
check(turned[1].rows[1].species == 10, "and the order is by the marked shares")
for hour, drawing in pairs(Icons.HOURS) do
  check(#drawing.rows == 7, hour .. " has 7 rows")
  for i, row in ipairs(drawing.rows) do check(#row == 7, hour .. " row " .. i) end
end

check(#Ways.meeting(ways, 118) == 3 and Ways.meeting(ways, 118)[1].way.key == "old", "every way of meeting one")
local own, all = Ways.count(ways, function(species) return species == 129 end)
check(own == 1 and all == 5, "a species counts once")
check(#Ways.of(nil, nil, AREAS, 4) == 0, "a map with no wild Pokemon")
check(Ways.of(header, nil, AREAS, 4, Ways.landOf(4))[1].label == "CAVE"
  and Ways.landOf(8) == "floor" and Ways.landOf(3) == "land", "what the land is, by the map's type")

for _, area in ipairs(AREAS) do
  check(Icons.WAYS[area.key] and Ways.LABELS[area.key], area.key .. " has a tile and a label")
end

-- The cursor: 10 Pokemon on the grass (8 and 2), 3 in the water.
local function way(count)
  local rows = {}
  for i = 1, count do rows[i] = { species = i } end
  return { rows = rows }
end
local grassWay, water = way(10), way(3)
local cursor = Cursor.new({ grassWay, water })
check(#cursor.lines == 3 and cursor.lines[1].first and not cursor.lines[2].first and cursor.lines[3].first,
  "eight a line, a new line for each way")
cursor:sideways(-1)
check(cursor.line == 3 and cursor.col == 3, "left of the first is the last")
cursor:sideways(1)
for _ = 1, 8 do cursor:sideways(1) end
check(cursor.line == 2 and cursor.col == 1, "right goes on to the next line")
cursor:vertical(-1)
cursor.col = 8
cursor:vertical(1)
check(cursor.col == 2 and select(2, cursor:at()).species == 10, "a shorter line takes its last one")
cursor = Cursor.new({ way(40), water })
cursor:vertical(-1)
check(cursor.line == 6 and cursor.top == 2 and cursor:at() == water, "the lines on screen follow it")
cursor:seek(nil, 9)
check(cursor.line == 2 and cursor.col == 1 and cursor.top == 1, "it goes to a Pokemon, and the screen with it")
cursor:seek(nil, 99)
check(cursor.line == 2, "and stays when that one is not there")
cursor:vertical(-1)
cursor:vertical(-1)
local above, below = cursor:more()
check(above and not below, "there is more above only")
cursor:vertical(1)
check(cursor.top == 0, "and back to the top")
cursor = Cursor.new({})
cursor:sideways(1)
cursor:vertical(1)
check(cursor:at() == nil, "an empty map has nothing under the cursor")

t.finish()
