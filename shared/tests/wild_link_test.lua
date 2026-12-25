-- What the other mods ask Advance Wild (shared/WildLink.lua), with it and
-- without it: run from the repository's root with
-- luajit shared/tests/wild_link_test.lua.
package.path = "./?.lua;" .. package.path
local WildLink = require("shared.WildLink")
local t = require("shared.tests.kit").new()
local check = t.check

local header, slots = { mapGroup = 3, mapNum = 19 }, { land = {} }
local alone = WildLink.new(function() return nil end)
check(alone.mode() == "game" and alone.guests(header) == nil and alone.guestOdds() == 1, "without it: no guests")
check(alone.hour() == nil and alone.marker("ROUTE", true) == nil and #alone.legends() == 0, "no hour, no legendaries")

local mode = "region"
local wild = {
  option = function(key) return key == "wild" and mode or nil end,
  guests = function() return { ["3:19"] = slots } end,
  guestOdds = 4,
  hour = function() return "night" end,
  marker = function(mapId, now) return mapId .. tostring(now) end,
  legends = function() return { "MEW" } end,
}
local link = WildLink.new(function() return wild end)
check(link.guests(header) == slots and link.guestOdds() == 4, "a map's guests")
check(link.guests({ mapGroup = 1, mapNum = 1 }) == nil and link.guests({}) == nil and link.guests(nil) == nil,
  "none on the others")
check(link.hour() == "night" and link.marker("ROUTE", true) == "ROUTEtrue" and link.legends()[1] == "MEW", "the rest")
wild.guestsOf = function(asked) return asked == header and "by its table" or nil end
check(link.guests(header) == "by its table", "asked by the table, since two regions number their maps alike")
mode = "game"
check(link.guests(header) == nil, "WILD on GAME: no guests")

t.finish()
