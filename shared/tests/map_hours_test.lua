-- The maps with a list of their own for each hour (shared/MapHours.lua): run
-- from the repository's root with luajit shared/tests/map_hours_test.lua.
package.path = "./?.lua;" .. package.path
local MapHours = require("shared.MapHours")
local Ways = require("shared.Ways")
local AREAS = require("shared.Areas")
local t = require("shared.tests.kit").new()
local check = t.check

local function near(a, b) return math.abs(a - b) < 1e-6 end
-- Twelve slots: `most` in the first ten (98 of 100), `few` in the last two.
local function land(most, few, level)
  local slots = {}
  for i = 1, 12 do slots[i] = { species = i <= 10 and most or few, minLevel = level, maxLevel = level } end
  return { land = { rate = 20, slots = slots } }
end
local CATERPIE, PARAS, ODDISH, LEDYBA = 1, 2, 3, 4
local lists = { now = "morning", parts = { "morning", "day", "night" },
  tables = { morning = land(LEDYBA, PARAS, 5), day = land(CATERPIE, PARAS, 6), night = land(ODDISH, PARAS, 7) } }
local function waysOf(header) return Ways.of(header, nil, AREAS, 1, "land", nil) end

local function rows(ways)
  local out = {}
  for _, row in ipairs(ways[1].rows) do out[row.species] = row end
  return out
end

local night = rows(MapHours.ways(lists, "night", waysOf))
check(night[ODDISH] and not night[CATERPIE] and not night[LEDYBA], "the night has its own")
check(night[ODDISH].side == "night" and night[ODDISH].day == 0 and night[ODDISH].morning == 0, "ODDISH is of the night")
check(night[PARAS].side == nil and near(night[PARAS].share, 2), "PARAS comes at any hour")
check(rows(MapHours.ways(lists, "morning", waysOf))[LEDYBA].side == "morning", "LEDYBA, of the morning")
check(rows(MapHours.ways(lists, "day", waysOf))[CATERPIE].side == "day", "CATERPIE, of the day")
check(Ways.hourMatters(MapHours.ways(lists, "day", waysOf)), "the hour matters there")

local whole = MapHours.whole(lists, waysOf)
local all = rows(whole)
check(#whole == 1 and #whole[1].rows == 4, "the whole day has the four, once each")
check(all[LEDYBA].side == "day" and near(all[LEDYBA].day, 98), "whoever tells two halves has the morning in the day")
check(all[ODDISH].side == "night" and all[ODDISH].day == 0, "and ODDISH at night")
check(all[PARAS].min == 5 and all[PARAS].max == 7, "with the levels of every hour")

local halves = { now = "day", parts = { "day", "night" },
  tables = { day = lists.tables.day, night = lists.tables.night } }
check(rows(MapHours.ways(halves, "day", waysOf))[CATERPIE].side == "day", "without a morning of its own: the day")

local sea
local hours = MapHours.new(function() return sea end)
check(hours.of("JO_ILEX_FOREST") == nil, "nothing without that mod")
sea = {}
check(hours.of("JO_ILEX_FOREST") == nil, "nor with one that does not tell")
sea.wildHours = function(mapId) return mapId == "JO_ILEX_FOREST" and lists or nil end
check(hours.of("JO_ILEX_FOREST") == lists and hours.of("EM_ROUTE101") == nil, "its lists, map by map")

t.finish()
