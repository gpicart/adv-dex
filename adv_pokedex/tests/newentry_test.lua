-- The entry of a new catch and the Pokemon on their shadows (src/dex/:
-- NewEntry, Ground, and what Native.lua hands the battle): run from the
-- repository's root with luajit adv_pokedex/tests/newentry_test.lua.
package.path = "./?.lua;" .. package.path
local Ground = require("adv_pokedex.src.dex.Ground")
local NewEntry = require("adv_pokedex.src.dex.NewEntry")
local Native = require("adv_pokedex.src.dex.Native")
local Entry = require("adv_pokedex.src.dex.Entry")
local Kit = require("shared.tests.kit")
local t = Kit.new()
local check = t.check

-- Ground: a box of pixels from left, top to right, bottom.
local function box(left, top, right, bottom)
  return Ground.measure(function(x, y) return x >= left and x < right and y >= top and y < bottom end)
end
local small, tall = box(10, 20, 50, 48), box(4, 0, 60, 64)
check(small.left == 10 and small.right == 50 and small.top == 20 and small.bottom == 48 and small.middle == 30,
  "measured")
check(box(0, 0, 0, 0) == nil, "an empty picture has no size")
local place = Ground.place(small, 0)
check(place.down == 12 and place.x == 30, "a short one goes down to the floor, its shadow under it")
check(Ground.place(small, 8).down == 4 and Ground.place(small, 8).w < place.w, "one in the air hangs, a smaller shadow")
check(Ground.place(tall, 0).down == 0 and Ground.place(tall, 6).down == 0, "a whole one is never cut")
local corner = Ground.place(box(0, 40, 8, 60), 0)
check(corner.x - corner.w >= -1, "a shadow stays in the picture")
check(Ground.place(nil, 0).down == 0, "not measured: as it was")

-- The brush: shadows drawn, one for a Pokemon that stands, none in the ground.
local shadows, pictures = 0, 0
love = { graphics = { setColor = function() end, ellipse = function() shadows = shadows + 1 end } }
local ui = { picture = function() pictures = pictures + 1 end }
Ground.install(ui, function() return {} end)
function ui.ground() return place end
for _, species in ipairs({ 50, 51, 52 }) do ui.stand(species, 0, 0, { shade = { 0, 0, 0 } }) end
check(shadows == 1 and pictures == 3, "Diglett and Dugtrio have no shadow")

-- NewEntry: its number and the way to the middle.
local dexes = { { species = { 7, nil, 9 } }, { species = { 1, 2, 3, 4 }, national = true } }
check(NewEntry.number(dexes, 9, 50) == 3 and NewEntry.number(dexes, 4, 50) == 4, "the first Pokedex with it")
check(NewEntry.number(dexes, 99, 50) == 50, "in none: the National number")
local from = { x = 42, y = 61, scale = 2 }
local x, y, scale = NewEntry.way(from, 0)
check(x == 42 and y == 61 and scale == 2, "it leaves from the page")
x, y, scale = NewEntry.way(from, 1)
check(x == 120 and y == 80 and scale == 1, "to the middle")
check(select(4, NewEntry.way(nil, 0)) == 0 and select(4, NewEntry.way(nil, 1)) == 1, "or comes out there")

-- Native: whose entry opens, and what the battle gets back.
local own, opened, given = {}, {}, nil
local function screen(name)
  return { show = function() end, handleInput = function() end, tasks = {},
    [name] = function(species) own[#own + 1] = species end }
end
local engine = { HoennDex = screen("showCaughtMon"), KantoDex = screen("showRegistration"),
  Pokemon = { picSpecies = function(species) return species end,
    frontPic = function(_, _, shiny) return { image = shiny and "shiny" or "plain" } end } }
local on = true
local function enabled() return on end
local function newEntry(species, caught) opened[#opened + 1] = { species = species, caught = caught } end
Native.installHoenn(engine, enabled, function() end, newEntry)
Native.installKanto(engine, enabled, function() end, newEntry)
engine.HoennDex.showCaughtMon(5, { personality = 7, otId = 1, shiny = true, onDone = function(back) given = back end })
check(#own == 0 and opened[1].species == 5 and opened[1].caught.image == "shiny", "Hoenn: ours, with its own colours")
opened[1].caught.done("picture")
check(given.sprite.img == "picture" and given.sprite.x == 120 and given.sprite.y == 80 and given.species == 5
  and given.personality == 7 and given.shiny, "the battle goes on with it")
local done = false
engine.KantoDex.showRegistration(6, { onDone = function() done = true end })
check(opened[2].species == 6 and not opened[2].caught.image, "Kanto: ours, the battle draws the Pokemon")
opened[2].caught.done()
check(done, "and goes on")
on = false
engine.HoennDex.showCaughtMon(8, {})
engine.KantoDex.showRegistration(9, {})
check(#opened == 2 and own[1] == 8 and own[2] == 9, "DEX STYLE on GAME: the game's own")

-- Entry: A on a new catch's reads what is left and then leaves.
local moved, left, moves = 0, 0, { 1, 2, 3, 4, 5 }
local m = { ["dex.Pages"] = {}, ["dex.Family"] = {}, ["dex.Where"] = {}, ["shared.Ways"] = {},
  ["dex.MapPage"] = {}, ["dex.SizePage"] = {},
  ["dex.Spots"] = { new = function() return { next = function() moved = moved + 1 return true end } end },
  ["dex.Facts"] = { info = function() return { text = "" } end, wrap = function() return {} end,
    moves = function() return moves end } }
local env = { ui = {}, sound = function() end, cry = function() end, state = function() return "caught" end,
  atlas = function() return {} end, where = function() end, regions = function() return {} end,
  Pokemon = { name = function() return "X" end, types = function() return { 1, 1 } end } }
local function newPage(textOnA)
  local list = { species = { 4 }, at = 1, fresh = true, game = "ruby", number = function() return 1 end,
    back = function() left = left + 1 end }
  return Entry.screen(m, env, list, { theme = function() end, rows = { MOVES = 3 }, textOnA = textOnA })
end
local function press(page, key) page.handleInput({ wasPressed = function(_, button) return button == key end }) end
local page = newPage(false)
press(page, "down")
check(left == 0 and page.view.species == 4, "UP and DOWN do nothing there")
press(page, "a")
check(left == 1, "A on INFO leaves")
press(page, "left")
press(page, "a")
check(left == 1 and page.view.top == 3, "A on a long tab: the next page")
press(page, "a")
check(left == 2, "and after the last one it leaves")
page = newPage(true)
press(page, "a")
check(left == 2 and page.view.reading, "the dark one: A shows the text")
press(page, "a")
check(left == 3, "and then leaves")
press(page, "b")
check(left == 4, "B leaves")

-- SELECT: the size on INFO, the list on WHERE, nothing on the others.
press(page, "select")
check(page.view.size, "SELECT on INFO: the size")
press(page, "b")
check(left == 4 and not page.view.size, "B goes back from it to INFO")
press(page, "select")
press(page, "right")
check(page.view.tab == "WHERE" and not page.view.size and page.view.onMap(), "RIGHT: WHERE, on the map")
press(page, "a")
check(moved == 0 and left == 5, "a new catch's A leaves from the map")
page.view.fresh = false
press(page, "a")
check(moved == 1 and left == 5, "any other's goes to the next place")
press(page, "select")
check(not page.view.onMap(), "SELECT: the list")
press(page, "right")
press(page, "left")
check(not page.view.onMap(), "which stays")
press(page, "right")
press(page, "select")
check(page.view.tab == "STATS" and not page.view.size and not page.view.onMap(), "nothing on STATS")
t.finish()
