-- The WHERE tab's map: whose pages it has, where each place is, the order of
-- the places and how far the map goes.  Run from the repository's root with
-- luajit adv_pokedex/tests/map_test.lua.
local Atlas = dofile("adv_pokedex/src/dex/Atlas.lua")
local Spots = dofile("adv_pokedex/src/dex/Spots.lua")
local MapPage = dofile("adv_pokedex/src/dex/MapPage.lua")
local SizePage = dofile("adv_pokedex/src/dex/SizePage.lua")
local t = dofile("shared/tests/kit.lua").new()
local check = t.check
local function equal(value, wanted, what) check(value == wanted, what .. ": " .. tostring(value)) end

-- Emerald's own: a town of two squares, a cave in it and one the map calls
-- like the town.
local names = { [0] = "TOWN", "CAVE", "TOWN", "NOWHERE" }
local places = { [0] = { x = 1, y = 0 }, { x = 2, y = 3, width = 2 }, { x = 5, y = 5 }, { x = 0, y = 0 } }
local hoenn = {
  Profile = { active = function() return { family = "rse" } end },
  HoennMap = { CURSOR_X_MIN = 1, CURSOR_Y_MIN = 2, mapSecAt = function(x, y) return y == 2 and x <= 2 and 0 or 9 end },
  Mapsec = { count = function() return 4 end, entry = function(id) return places[id] end,
    name = function(id) return names[id] or "" end },
}
local atlas = Atlas.new(hoenn, function() end)
check(#atlas.pages == 1 and atlas.pages[1].name == "HOENN", "Emerald: one page")
local page, squares = atlas:find(nil, "TOWN")
check(page == 1 and #squares == 2 and squares[2].x == 1 and squares[2].y == 0 and not squares[1].inside,
  "a town has its squares, and not the one inside another with its name")
page, squares = atlas:find(nil, "CAVE")
check(page == 1 and #squares == 2 and squares[2].x == 3 and squares[2].inside, "a cave of two squares")
check(not atlas:find(nil, "NOWHERE") and not atlas:find("kanto", "TOWN"), "and what is on no page")

-- FireRed's: four pages, with the places it does not name.
local function layout(name, at, id)
  local map, dungeon = {}, {}
  for y = 0, 14 do
    map[y], dungeon[y] = {}, {}
    for x = 0, 21 do map[y][x], dungeon[y][x] = 197, 197 end
  end
  map[0][at] = id
  dungeon[1][at] = id + 10
  return { name = name, map = map, dungeon = dungeon }
end
local kanto = {
  Profile = { active = function() return { family = "frlg" } end },
  KantoMap = { MAPSEC_NONE = 197, ensureGenerated = function() end,
    LAYOUTS = { [0] = layout("kanto", 4, 1),
      layout("sevii123", 0, 2), layout("sevii45", 0, 3), layout("sevii67", 0, 4) } },
  Sections = { getPlaceName = function(_, id)
    return id == 11 and "VERMILION CITY" or id == 14 and "TANOBY CHAMBERS" or "PLACE " .. id
  end },
}
local four = Atlas.new(kanto, function() end)
page, squares = four:find(nil, "PLACE 1")
check(#four.pages == 4 and page == 1 and squares[1].x == 7, "FireRed: four pages, in the middle of the picture")
check(four:find(nil, "PLACE 4") == 4 and four:find(nil, "RIXY CHAMBER") == 4 and four:find(nil, "S.S. ANNE") == 1,
  "each place on its page")

-- Another mod's.
local function lent(region, name, list)
  return { region = region, name = name, squares = function() return list end }
end
local sea = Atlas.new(hoenn, function()
  return { lent("hoenn", "HOENN"), lent("kanto", "KANTO", { TOWN = { { x = 9, y = 9 } } }),
    lent("kanto", "SEVII", { ISLE = { { x = 1, y = 1 } } }) }
end)
check(sea:find("hoenn", "CAVE") == 1 and sea:find("kanto", "TOWN") == 2 and not sea:find("kanto", "CAVE"),
  "two regions with the same name for a town")
check(sea:home("kanto") == 2 and sea:home("johto") == 1, "where a region starts")
check(Atlas.new(hoenn, function() end, "hoenn"):find("hoenn", "TOWN") == 1, "nobody's maps: the game's own region")

-- The places.
local function row(name, icon, share, region) return { name = name, icon = icon, share = share, region = region } end
local rows = { row("ISLE", "land", 90, "kanto"), row("TOWN", "water", 80, "hoenn"), row("TOWN", "old", 70, "hoenn"),
  row("TOWN", "land", 60, "kanto"), row("TOWN", "gift", nil, "hoenn"), row("EVOLVE X", "evolve"),
  row("TOWN", "good", 5, "hoenn") }
local spots = Spots.new(sea, rows, { "kanto", "hoenn" })
local order = {}
for i, place in ipairs(spots.places) do order[i] = place.name .. " " .. (place.region or "-") end
equal(table.concat(order, ", "), "TOWN kanto, ISLE kanto, TOWN hoenn, EVOLVE X -",
  "by region, the player's first, then by page, and the ones on none last")
local town = spots.places[3]
check(#town.rows == 4 and table.concat(town.ways, " ") == "water old gift" and town.kind == "water",
  "one place, up to three of its ways, the colour of the best")
local open, on = spots:open()
check(open.name == "KANTO" and #on == 1, "the page of the first")
spots:next()
open = spots:open()
check(open.name == "SEVII" and spots:place().name == "ISLE", "the next is on another page")
spots:next()
spots:next()
open = spots:open()
check(open.name == "KANTO" and not spots:empty(), "one on no page: the first page stays")
check(spots:next() and spots.at == 1, "and round")

local function empty(list) return Spots.new(sea, list, { "kanto" }):empty() end
equal(empty({}), "NOT IN THIS GAME", "nothing at all")
equal(empty({ row("EVOLVE X", "evolve") }), "NOT FOUND IN THE WILD", "only by evolving")
equal(empty({ row("MOON", "land", 5, "kanto") }), "NOT ON THE MAP", "a wild one on no page")
check(not Spots.new(sea, { rows[1] }, {}):next(), "with only one there is no next")

-- How far the map goes.
local function scroll(w, h, x, y)
  return MapPage.scroll({ w = w, h = h }, x and { squares = { { x = x, y = y } } }, Atlas)
end
local function at(name, dx, dy, x, y) check(dx == x and dy == y, ("%s: %s, %s"):format(name, dx, dy)) end
local dx, dy = scroll(228, 126)
at("a box with room has the map in its middle", dx, dy, -2, -3)
dx, dy = scroll(188, 100, 0, 0)
at("the first corner, with room for the mark", dx, dy, -3, -3)
dx, dy = scroll(188, 100, 27, 14)
at("and the last", dx, dy, 39, 23)
dx, dy = scroll(188, 100, 13, 7)
at("the middle", dx, dy, 14, 10)

check(SizePage.scale(256) == 1 and SizePage.scale(512) == 0.5 and SizePage.scale(nil) == 1 and SizePage.scale(0) == 1,
  "the games' scales")
t.finish()
