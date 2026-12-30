-- SELECT and START inside the DexNav (src/DexNav.lua): the other half of the
-- day, and the map's button.  Run from the repository's root with
-- luajit adv_dexnav/tests/hour_test.lua.
package.path = "./?.lua;" .. package.path
local Kit = require("shared.tests.kit")
local t = Kit.new()
local check = t.check
local SRC = "adv_dexnav.src."
local m = { ["shared.Icons"] = {}, ["shared.Ways"] = require(SRC .. "shared.Ways") }
for _, name in ipairs({ "Cursor", "Chain", "Call", "DexNav" }) do m[name] = require(SRC .. name) end

local SHARES = { day = { 70, 30 }, night = { 20, 80 } }
local clock, matters, assigned, calls, fought = "day", true, false, false, nil
local parts = { "day", "night" }

-- Two species on the grass, the likeliest first.
local function ways(hour)
  local rows = {}
  for species = 1, 2 do
    rows[species] = { species = species, share = (SHARES[hour] or { 50, 50 })[species],
      day = matters and SHARES.day[species] or nil, night = matters and SHARES.night[species] or nil }
  end
  table.sort(rows, function(a, b) return a.share > b.share end)
  return { { key = "land", label = "GRASS", rows = rows } }
end

local env = {
  Pokemon = { name = tostring, types = function() return { 0, 0 } end },
  ways = ways, hour = function() return clock end,
  parts = function() return parts end, title = function() return "ROUTE" end,
  state = function() return "caught" end, sound = function() end, close = function() end,
  calls = function() return calls end, around = function() return { canFight = true } end,
  random = function() return 0 end, fight = function(_, encounter) fought = encounter end,
  chain = function() end,
  select = { get = function() return assigned end, toggle = function() assigned = not assigned end },
}
local function press(screen, key)
  screen.handleInput({ wasPressed = function(_, button) return button == key end })
end
local function under(screen) return select(2, screen.view.cursor:at()) end

local screen = m.DexNav.screen(m, env)
local view = screen.view
check(view.hour == "day" and under(screen).species == 1, "it opens on the game's hour")
press(screen, "select")
check(view.hour == "night" and view.now == "day", "SELECT shows the night, and the game's hour stays")
check(under(screen).species == 1 and under(screen).share == 20 and view.cursor.col == 2,
  "the cursor stays on its Pokemon, with the night's share")
check(view.meeting(1)[1].row.share == 20, "and the card has the night's too")
press(screen, "a")
press(screen, "select")
press(screen, "start")
check(screen.card and view.hour == "night" and not assigned, "on the card they do nothing")
press(screen, "b")
press(screen, "select")
check(view.hour == "day" and under(screen).share == 70, "SELECT again: back to the day")

press(screen, "start")
check(assigned and view.notice:find("opens"), "START puts it on the map's SELECT, and says so")
press(screen, "start")
check(not assigned and view.notice:find("free"), "and takes it off")
press(screen, "right")
check(view.notice == nil, "the notice goes with the next button")

screen = m.DexNav.screen(m, env, true)
press(screen, "select")
check(screen.view.hour == "day", "the SELECT that opened it is not one of its own")
press(screen, "left")
press(screen, "select")
check(screen.view.hour == "night", "the next one is")

matters = false
screen = m.DexNav.screen(m, env)
press(screen, "select")
check(not screen.view.byHour and screen.view.hour == "day", "nothing where the hour changes nothing")
clock = nil
screen = m.DexNav.screen(m, env)
press(screen, "select")
check(not screen.view.byHour and screen.view.hour == nil, "nor without a clock")

-- A map with a list for each part: 1 comes at any hour, 2 only at night.
clock, parts, calls = "morning", { "morning", "day", "night" }, true
local LISTS = { morning = { 100, 0 }, day = { 90, 10 }, night = { 40, 60 } }
function env.ways(hour)
  local rows = {}
  for species, share in ipairs(LISTS[hour]) do
    if share > 0 then
      rows[#rows + 1] = { species = species, share = share, min = share, max = share, morning = LISTS.morning[species],
        day = LISTS.day[species], night = LISTS.night[species] }
    end
  end
  return { { key = "land", label = "GRASS", rows = rows } }
end
screen = m.DexNav.screen(m, env)
view = screen.view
check(view.hour == "morning" and view.all == 2, "it opens on the morning, and counts who comes at any hour")
press(screen, "select")
check(view.hour == "day", "SELECT: the day")
press(screen, "select")
check(view.hour == "night" and #view.ways[1].rows == 2, "again: the night, with its own")
press(screen, "right")
press(screen, "a")
check(view.refusal == m.Call.REFUSALS.hour, "who does not come now cannot be called")
press(screen, "a")
check(fought == nil, "nor does A do it")
press(screen, "left")
press(screen, "a")
check(view.refusal == nil and fought.species == 1 and fought.level == 100, "the others can, at this hour's levels")
press(screen, "b")
press(screen, "select")
check(view.hour == "morning", "and around")

-- With WILD SCALING, a row that evolved: SELECT on the card calls its base.
function env.ways()
  local row = { species = 2, share = 100, min = 24, max = 24, lives = 1, base = 1,
    rolls = { { species = 1, level = 14, weight = 100 } } }
  return { { key = "land", label = "GRASS", rows = { row } } }
end
screen, fought = m.DexNav.screen(m, env), nil
press(screen, "a")
press(screen, "select")
check(fought and fought.species == 1 and fought.level == 14 and fought.keepSpecies, "SELECT on the card: the base")
press(screen, "a")
check(fought.species == 1 and not fought.keepSpecies, "A: the one that evolves")
fought, calls = nil, false
press(screen, "select")
check(fought == nil, "nothing with DEXNAV CALL off")

-- The sun and the moon in the area, only at their own hour.
local mark = require(SRC .. "AreaView").mark
local HOURS = { morning = 1, day = 2, night = 3 }
local function marked(hour, row) return mark({ hour = hour, icons = { HOURS = HOURS } }, row) end
local zubat, caterpie = { side = "night", morning = 5, day = 9, night = 35 }, { side = "day", morning = 25, day = 30 }
check(marked("night", zubat) == 3 and not marked("day", zubat) and not marked("morning", zubat), "no moon by day")
check(marked("day", caterpie) == 2 and marked("morning", caterpie) == 2 and not marked("night", caterpie),
  "the sun, by day and in a morning that is as good")
check(not marked("morning", { side = "day", morning = 5, day = 30 }), "not in a morning that is worse")
check(not marked("day", { day = 5, night = 5 }) and not marked(nil, {}), "nor on who comes at any hour")

t.finish()
