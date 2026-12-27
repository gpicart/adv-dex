-- The closed Pokedex's list, its filters and its cursor (src/dex/Roster.lua),
-- and the swipe's pace (src/dex/Swipe.lua): run from the repository's root
-- with luajit adv_pokedex/tests/roster_test.lua.
package.path = "./?.lua;" .. package.path
local Roster = require("adv_pokedex.src.dex.Roster")
local Swipe = require("adv_pokedex.src.dex.Swipe")
local Kit = require("shared.tests.kit")
local t = Kit.new()
local check = t.check

-- 50 species in the region, 100 in all; odd ones caught, those that end in 0
-- unseen, the rest only seen.  Type 1 for all, 2 too for the first ten.
local function range(from, to)
  local out = {}
  for i = from, to do out[#out + 1] = i end
  return out
end
local function state(species) return species % 10 == 0 and "unseen" or species % 2 == 1 and "caught" or "seen" end
local function new(all)
  return Roster.new({
    dexes = { { name = "HOENN", species = range(51, 100) },
      all and { name = "NATIONAL", species = range(1, 100) } or nil },
    state = state, types = function(species) return { 1, species <= 60 and 2 or 1 } end,
    name = function(species) return species < 55 and "ABRA" or "MEW" end,
    typeNames = { { 1, "FIGHT" }, { 2, "FLYING" } }, columns = 8, rows = 4,
  })
end

local r = new(false)
check(#r.list == 50 and r:species() == 51 and r:number(51) == 1 and r.caught == 25, "the region's, from the first")
check(not r:move(-1) and not r:move(-8) and r.at == 1, "nowhere to go before the first")
check(r:move(8) and r.at == 9 and r.top == 0, "DOWN")
for _ = 1, 3 do r:move(8) end
check(r.at == 33 and r.top == 1, "the fifth line scrolls: " .. r.top)
r:move(8)
check(r:move(8) and r.at == 49, "the last line")
check(not r:move(8), "and no further")
r:go(46)
check(r:move(8) and r.at == 50, "a short last line takes the cursor at its end: " .. r.at)
check(r.top == 3 and r:lines() == 7, "the last four lines on show")
check(r:move(-1) and r.at == 49 and r.top == 3, "LEFT scrolls nothing")

-- The filters.
r:go(3)
r:turn("show", 1)
check(#r.list == 45 and r:species() == 53, "SEEN, on the same one")
r:turn("show", 1)
check(#r.list == 25, "CAUGHT")
r:turn("show", 1)
check(#r.list == 25 and r:species() == 52 and r.at == 1, "MISSING: the first, 53 is caught")
check(r:label("show") == "MISSING" and r:filtered(), "it says so")
r:turn("show", 1)
check(not r:filtered(), "round to ALL")
r:turn("type", -1)
check(r:label("type") == "FLYING" and #r.list == 9, "a type leaves the unseen out: " .. #r.list)
r:turn("letter", 1)
check(r:label("letter") == "A" and #r.list == 4, "and a letter with it")
r:turn("letter", 1)
check(#r.list == 0 and r:species() == nil and not r:move(1), "nothing fits, nothing breaks")
local none, at = r:known()
check(#none == 0 and at == nil, "nothing to open")
r:clear()
check(#r.list == 50 and r:species() == 51, "cleared")

-- Who has an entry.
r:go(11)
local known, place = r:known()
check(#known == 45 and known[place] == 61, "the seen ones, and the place among them")
r:go(10)
check(select(2, r:known()) == nil, "an unseen one has none")

-- The two Pokedexes.
check(not r:turn("dex", 1), "one Pokedex does not turn")
local n = new(true)
n:go(5)
check(n:turn("dex", 1) and n:species() == 55 and n:number(55) == 55 and #n.list == 100, "NATIONAL, same one")
check(n:find(1) and n.top == 0 and not n:find(400), "found, or not")

-- The names of the dexes, by the narrow font's widths: up to four, clear of
-- the ball and the number of the caught ones.
local Cover = require("adv_pokedex.src.dex.Cover")
local DarkList = require("adv_pokedex.src.dex.DarkList")
local WIDTHS = { KANTO = 24, JOHTO = 24, HOENN = 24, ["NAT'L"] = 24, NATIONAL = 42 }
local function width(name) return WIDTHS[name] end
for _, names in ipairs({ { "HOENN" }, { "HOENN", "NATIONAL" }, { "KANTO", "HOENN", "NAT'L" },
  { "KANTO", "JOHTO", "HOENN", "NAT'L" } }) do
  for label, screen in pairs({ device = { Cover.tabs, 238 }, dark = { DarkList.tabs, 172 } }) do
    local tabs, ball = screen[1](names, width)
    local last = tabs[#tabs]
    check(#tabs == #names and last.x + last.w < ball and ball + 11 + 18 <= screen[2],
      ("%s, %d dexes: the names end at %d, the ball is at %d"):format(label, #names, last.x + last.w, ball))
  end
end

-- The swipe.
check(Swipe.ease(0) == 0 and Swipe.ease(1) == 1 and Swipe.ease(2) == 1 and Swipe.ease(0.3) > 0.6, "it starts fast")
local swipe = Swipe.new(nil, nil, true)
check(not Swipe.update(swipe, 0.2) and Swipe.update(swipe, 0.21), "0.4 seconds")
t.finish()
