-- The page of "A Tale Across the Sea" (src/SeaPage.lua) and the warp by
-- region, over stand-ins for the engine and that mod.
local Kit = dofile("adv_debug/tests/kit.lua")
local t = Kit.new()
local Menu, SeaPage, Warp = Kit.module("Menu"), Kit.module("SeaPage"), Kit.module("Warp")

local touched, log = 0, {}
local menu = Menu.new({ open = function() end, close = function() end, sound = function() end,
  leave = function() log[#log + 1] = "leave" end })
local function choose(label)
  for i, row in ipairs(menu:top().rows) do
    if row.label == label then
      menu:top():pick(i)
      menu:handleInput(Kit.pad("a"))
      return row
    end
  end
  t.check(false, "a row " .. label)
end
local function rowOf(label)
  for _, row in ipairs(menu:top().rows) do if row.label == label then return row end end
end

-- Two regions, the player in Kanto.
local flags = {}
local function region(id, name, family, prefix)
  local out, badges = { id = id, name = name, family = family }, {}
  function out.owns(map) return map:find("^" .. prefix) ~= nil end
  function out.flag(flag) return id .. " " .. flag end
  function out.hasBadge(i) return badges[i] == true end
  function out.setBadge(i, on) badges[i] = on end
  function out.badges() local n = 0 for i = 1, 8 do n = n + (badges[i] and 1 or 0) end return n end
  function out.league() return flags[out.flag("FLAG_SYS_GAME_CLEAR")] == true end
  return out
end
local kanto, hoenn = region("kanto", "KANTO", "frlg", "FR_"), region("hoenn", "HOENN", "rse", "EM_")
local both, sea = { kanto, hoenn }, nil
local session = {}
local parts = { Flags = { setFlag = function(_, _, flag, on) flags[flag] = on end },
  Runtime = { getSession = function() return session end }, Space = { getStore = function() return {} end } }
local PLACES = { "VICTORY ROAD", "PALLET TOWN" }
local world = {
  touch = function() touched = touched + 1 end, tabKey = function() return "L/R" end,
  here = function() return "PALLET TOWN" end,
  places = function() return both end,
  regions = { list = function() return both end, joined = function() return #both > 1 end },
  maps = function() return {
    FR_VICTORY_ROAD_1F = { regionMapSectionId = 1, mapType = 4 },
    EM_VICTORY_ROAD_1F = { regionMapSectionId = 1, mapType = 4 },
    FR_PALLET_TOWN = { regionMapSectionId = 2, mapType = 1 },
  } end,
  nameOf = function(_, section) return PLACES[section] end,
}
Warp.install(menu, world)
SeaPage.install(menu, parts, world, function() return sea end)

menu:open()
t.equal(#menu:top().rows, 1, "no row without the mod")
sea = { tests = { land = function(id) log[#log + 1] = "lands in " .. id end } }
menu:open()
t.equal(rowOf(SeaPage.LABEL).value, "Kanto", "with it, the region the player is in")

-- The badges.
choose(SeaPage.LABEL)
t.equal(#menu:top().rows, 8, "four rows for each region")
t.equal(menu:top().rows[1].value, "You are here", "the player's first")
kanto.setBadge(2, true)
choose("Kanto's badges")
t.equal(rowOf("Cascade Badge").value, "Yes", "Kanto's by name")
choose("Boulder Badge")
t.check(kanto.hasBadge(1) and not hoenn.hasBadge(1), "one, only in its region")
choose("All of them")
t.equal(kanto.badges(), 8, "all of them")
choose("All of them")
t.equal(kanto.badges(), 0, "and none")
menu:back()
hoenn.setBadge(1, true)
menu:top():refresh()
local pips = rowOf("Hoenn's badges").pips
t.check(#pips == 8 and pips[1] and not pips[2], "a mark for each badge")
t.check(#menu:top():layout() > 0, "drawn")

-- The Leagues.
choose("Kanto's League won")
t.check(kanto.league() and not hoenn.league() and session.game_cleared == nil, "Kanto's League alone")
choose("Hoenn's League won")
t.check(hoenn.league() and session.game_cleared == true, "Hoenn's, as Emerald keeps it")
t.equal(touched, 5, "each change copied the save first")

-- The warp has one region's places at a time.
choose("Warp in Hoenn")
t.equal(menu:top().title, "Warp in Hoenn", "a region's own warp")
t.equal(#menu:top().rows, 0, "no town of Hoenn's here")
menu:handleInput(Kit.pad("r"))
menu:handleInput(Kit.pad("r"))
t.equal(menu:top().rows[1].value, nil, "Victory Road is one map, not both regions'")
menu:back()
choose("Warp in Kanto")
t.equal(#menu:top().tabs, 4, "Kanto's has the Sevii Islands")
t.equal(menu:top().rows[1].label, "Pallet Town", "and starts on its own first tab")
menu:back()

choose("Sail to Hoenn")
t.equal(table.concat(log, ", "), "leave, lands in hoenn", "sails out of the menu, as the boat does")

-- Johto has a row of its own: no League, and its places by its maps' ids.
local Johto = Kit.module("Johto")
local own = { JO_VIOLET_CITY = { mapType = 2 }, JO_VIOLET_GYM = { mapType = 8 }, JO_ROUTE_29 = { mapType = 3 },
  JO_SPROUT_TOWER_1F = { mapType = 8 } }
local store = {}
local johtoParts = { Flags = { getFlag = function(_, _, id) return store[id] end,
  setFlag = function(_, _, id, on) store[id] = on end }, Space = { getStore = function() return {} end } }
t.equal(Johto.row(johtoParts, { FR_PALLET_TOWN = {} }), nil, "no Johto in a game without it")
local johto = Johto.row(johtoParts, own)
johto.setBadge(8, true)
t.check(store[0x3107] and johto.hasBadge(8) and johto.badges() == 1, "its badges")
t.equal(Johto.nameOf("JO_VIOLET_GYM", own), "VIOLET CITY", "a house is of its town")
t.equal(Johto.nameOf("JO_SPROUT_TOWER_1F", own), "SPROUT TOWER", "a floor, of its tower")
t.equal(Johto.nameOf("JO_ROUTE_29", own), "ROUTE 29", "a route keeps its number")
both = { johto, kanto, hoenn }
menu:open()
choose(SeaPage.LABEL)
t.equal(#menu:top().rows, 11, "three rows for Johto, which has no League")
t.check(rowOf("Sail to Johto") and rowOf("Warp in Johto") and rowOf("Johto's badges"), "its own")

both = { hoenn }
menu:open()
t.equal(#menu:top().rows, 1, "one region: no row")
choose("Warp to map")
t.equal(menu:top().title, "Warp to map", "and the warp as ever")
t.finish()
