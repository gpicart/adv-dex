-- The regions of the running game (shared/Regions.lua) and a mod's people in
-- each (shared/Story.lua): run from the repository's root with
-- luajit shared/tests/regions_test.lua.
package.path = "./?.lua;" .. package.path
local Regions = require("shared.Regions")
local Story = require("shared.Story")
local t = require("shared.tests.kit").new()
local check = t.check

local profile = { id = "firered", family = "frlg" }
local set, sea = { [0x82C] = true }, nil
local NATIONAL = { MEW = 151, RAIKOU = 243, REGICE = 378, CELEBI = 251 }
local parts = {
  Flags = {
    active = function() return { IDS = { FLAG_SYS_GAME_CLEAR = 0x82C, FLAG_BADGE01_GET = 0x820 } } end,
    countBadges = function() return 5 end,
    getFlag = function(_, _, id) return set[id] == true end,
  },
  Pokemon = { speciesFromName = function(name) return name end, national = function(name) return NATIONAL[name] end },
  Profile = { active = function() return profile end },
  Space = { getStore = function() return {} end },
  Runtime = {}, TextIR = {},
}
local regions = Regions.new(parts, function() return sea end)
local env = Story.new(parts)
local kanto, hoenn = Story.of(env, regions, "kanto"), Story.of(env, regions, "hoenn")

-- Any other game is one region.
check(#regions.list() == 1 and not regions.joined(), "one region")
check(regions.of("ANY_MAP").id == "kanto" and regions.get("hoenn") == nil, "FireRed is Kanto")
check(hoenn.state() == nil, "and has no Hoenn")
check(regions.added("ANY_MAP") == nil, "nor any region added")
local state = kanto.state()
check(state.game == "firered" and state.badges == 5 and state.league == true, "its badges and its League")
check(kanto.flagId("FLAG_BADGE01_GET") == 0x820 and kanto.flagId(206) == 206, "its flags, by name or number")
check(kanto.mapId("ROUTE1") == "FR_ROUTE1" and kanto.mapId("SEVII_ONE_ISLAND") == "SEVII_ONE_ISLAND", "its maps")
check(kanto.sprite(62) == 62 and not kanto.across("REGICE"), "its pictures, and nobody is left to another region")
profile = { id = "ruby", family = "rse" }
check(hoenn.state().game == "ruby" and hoenn.mapId("ROUTE101") == "RU_ROUTE101", "Ruby is Hoenn")
check(kanto.state() == nil, "and has no Kanto")

-- Kanto inside Emerald.
profile = { id = "emerald", family = "rse" }
local function row(id, game, family, badges, shift)
  return { id = id, game = game, family = family,
    owns = function(mapId) return (mapId:find("^FR_") ~= nil) == (id == "kanto") end,
    flag = function(name) return (tonumber(name) or 0x820) + shift end, sprite = function(n) return n + shift end,
    badges = function() return badges end, league = function() return id == "hoenn" end }
end
local rows = { row("kanto", "leafgreen", "frlg", 2, 10000), row("hoenn", "emerald", "rse", 8, 0) }
sea = { regions = function() return rows end }
check(regions.joined() and regions.list()[1].id == "kanto", "two regions, the player's first")
check(regions.of("FR_ROUTE1").id == "kanto" and regions.of("EM_ROUTE101").id == "hoenn", "each map is of one")
check(regions.added("FR_ROUTE1").id == "kanto" and not regions.added("EM_ROUTE101"), "Kanto is the one added")
check(kanto.state().badges == 2 and not kanto.state().league and hoenn.state().badges == 8 and hoenn.state().league,
  "each with its own badges and League")
check(kanto.mapId("ROUTE1") == "FR_ROUTE1" and hoenn.mapId("ROUTE101") == "EM_ROUTE101", "and its own maps")
check(kanto.sprite(62) == 10062 and hoenn.sprite(62) == 62, "and pictures")
check(hoenn.across("MEW") and not hoenn.across("RAIKOU") and not hoenn.across("REGICE"),
  "Hoenn leaves Kanto's 151 to it")
check(kanto.across("REGICE") and not kanto.across("RAIKOU") and not kanto.across("MEW"), "Kanto leaves Hoenn's to it")

-- Johto, with a story of its own for CELEBI.
local open = {}
check(not regions.drawn("johto") and not hoenn.across("CELEBI"), "a version that says nothing of Johto has it closed")
sea.drawnRegions = function() return open end
check(not regions.drawn("johto") and not hoenn.across("CELEBI") and not kanto.across("CELEBI"),
  "Johto closed: CELEBI is in both")
open[1] = { id = "johto" }
check(regions.drawn("johto") and #regions.list() == 2, "Johto open, and still not in the list")
check(hoenn.across("CELEBI") and kanto.across("CELEBI"), "CELEBI is left to it")
check(not hoenn.across("RAIKOU") and not kanto.across("RAIKOU"), "and nobody else")

t.finish()
