-- The new Pokedex's data (src/dex/: Scripted, Family, Where, Facts, Marks):
-- run from the repository's root with luajit adv_pokedex/tests/dex_test.lua.
package.path = "./?.lua;" .. package.path
local Scripted = require("adv_pokedex.src.dex.Scripted")
local Family = require("adv_pokedex.src.dex.Family")
local Where = require("adv_pokedex.src.dex.Where")
local Facts = require("adv_pokedex.src.dex.Facts")
local Marks = require("adv_pokedex.src.dex.Marks")
local Icons = require("shared.Icons")
local Kit = require("shared.tests.kit")
local t = Kit.new()
local check = t.check

-- Scripted: through goto and call, once a map, no species from a variable.
local scripts = {
  a = { { op = "lock" }, { op = "goto_if", 1, target = "b" }, { op = "call", target = "a" } },
  b = { { op = "givemon", 5, 25 }, { op = "givemon", 5, 25 }, { op = "givemon", 0x8004, 10 } },
  c = { { op = "setwildbattle", 7, 40, 0 } }, d = { { op = "giveegg", 9 } }, lost = { { op = "givemon", 8, 5 } },
}
local maps = {
  HOUSE = { objects = { { scriptKey = "a" } } },
  CAVE = { coordEvents = { { scriptKey = "c" } }, mapScripts = { onFrame = { { script = "d" } } } },
}
local found = Scripted.scan(scripts, maps, function(species) return species < 412 end)
check(#found[5] == 1 and found[5][1].map == "HOUSE" and found[5][1].kind == "gift" and found[5][1].level == 25,
  "a gift, once")
check(found[7][1].kind == "battle" and found[7][1].map == "CAVE", "one that waits")
check(found[9][1].kind == "egg" and not found[9][1].level, "an egg, no level")
check(not found[8] and not found[0x8004], "no script of no map, no variable")

-- Family: 1 -> 2 (level) -> 3 (trade) or 4 (with item 199); 5 -> 6, 7 by
-- the clock; 8's eggs are 9's.
local ROWS = {
  [1] = { { method = 4, param = 16, target = 2 } },
  [2] = { { method = 5, param = 0, target = 3 }, { method = 6, param = 199, target = 4 } },
  [5] = { { method = 2, param = 0, target = 6 }, { method = 3, param = 0, target = 7 } },
}
local rules = { kanto = false, tradeEvos = true, level = 37,
  item = function(id) return id == 199 and "METAL COAT" or id == 93 and "SUN STONE" or "MOON STONE" end }
local family = Family.new({ last = 9, evolutions = function(s) return ROWS[s] or {} end,
  rules = function() return rules end, eggOf = function(s) return s == 8 and 9 or s end,
  species = function(name) return name == "AZURILL" and 9 or nil end })
local function steps(species)
  local out = {}
  for i, step in ipairs(family.steps(species)) do out[i] = step.from .. ">" .. step.to .. " " .. step.how end
  return table.concat(out, "; ")
end
check(steps(4) == "1>2 LV 16; 2>3 LV 37; 2>4 METAL COAT", "the family from its last: " .. steps(4))
check(steps(5) == "5>6 HAPPY, DAY; 5>7 HAPPY, NIGHT", "the clock: " .. steps(5))
check(steps(9) == "", "a family of one")
rules.kanto = true
check(steps(6) == "5>6 SUN STONE; 5>7 MOON STONE", "Kanto's stones: " .. steps(6))
rules.tradeEvos = false
check(steps(1) == "1>2 LV 16; 2>3 TRADE; 2>4 TRADE, METAL COAT", "TRADE EVOS off: " .. steps(1))
check(family.from(1) == nil and family.from(3).from == 2, "who it evolves from")
check(family.parent(9).species == 8 and family.parent(9).note == "HOLDING SEA INCENSE", "whose eggs")
for method = 1, 15 do
  local text = Family.how({ method = method, param = 20 }, { item = function() return "x" end })
  check(text ~= "?" and #text <= 16, "method " .. method .. " fits: " .. text)
end

-- Where: the best share of a place's maps, legends, scripts, tickets.
local NUMBERS = { LATIAS = 20, LATIOS = 21, MEW = 22, KYOGRE = 23, RAIKOU = 24 }
local wild = "region"
local env = {
  species = function(name) return NUMBERS[name] end,
  placeOf = function(map) return map .. "!" end,
  game = function() return { id = "emerald", family = "rse", wild = wild } end,
  regions = function() return { { id = "own", game = "emerald", family = "rse" } } end,
  scripted = function() return found end,
  legends = function() return { { name = "KYOGRE", level = 45, map = "SEA", when = "league" } } end,
  eachMap = function(fn)
    local function land(share, min, max, guest)
      return { { key = "cave", rows = { { species = 1, share = share, min = min, max = max, guest = guest } } } }
    end
    fn("ROAD", land(20, 5, 6, false))
    fn("TUNNEL", land(10, 4, 8, false))
    fn("TUNNEL", land(30, 9, 9, true))
  end,
}
local function nameOf(species) return "#" .. species end
local function rows(species) return Where.rows(Where.index(env), species, family, nameOf) end
local one = rows(1)
check(#one == 2 and one[1].name == "TUNNEL" and one[2].name == "ROAD", "the likeliest place first")
check(one[1].share == 30 and one[1].min == 4 and one[1].max == 9 and one[1].guest, "a place's floors in one row")
check(rows(2)[1].name == "EVOLVE #1" and rows(2)[1].note == "LV 16", "not wild: evolve")
check(rows(7)[1].name == "CAVE!" and rows(7)[1].note == "LV 40, WAITS THERE", "from a script")
check(rows(9)[1].note == "EGG, A GIFT" and #rows(9) == 1, "a gift egg, no other egg said")
check(rows(23)[1].note == "LV 45, AFTER THE LEAGUE" and rows(23)[1].guest, "a legendary's spot")
check(#rows(20) == 2 and rows(20)[2].note == "WITH THE EON TICKET", "roams, and the ticket")
check(#rows(22) == 0, "Mew's ticket is NATIONAL's")
wild = "national"
check(rows(22)[1].name == "FARAWAY ISLAND", "and there it is")
wild = "game"
check(#rows(20) == 1, "GAME: no tickets")
-- By the hour: 1 comes more at night in the tunnel's first floor only.
env.eachMap = function(fn)
  local function land(row)
    row.species, row.min, row.max = 1, 5, 5
    return { { key = "cave", rows = { row } } }
  end
  fn("ROAD", land({ share = 40 }))
  fn("TUNNEL", land({ share = 30, day = 15, night = 60, side = "night" }))
  fn("TUNNEL", land({ share = 20 }))
end
local byHour = rows(1)
check(byHour[1].name == "TUNNEL" and Where.best(byHour[1]) == 60, "the likeliest at its best hour first")
check(byHour[1].day == 20 and byHour[1].share == 30 and byHour[1].side == "night", "each hour's best floor")
check(byHour[2].side == nil and Where.best(byHour[2]) == 40, "one for any hour: its share")
-- Two regions in one game: a place of each is a row, and each one's tickets.
env.eachMap = function(fn)
  local function land(share)
    return { { key = "cave", rows = { { species = 1, share = share, min = 5, max = 5 } } } }
  end
  fn("CAVE", land(20), "kanto")
  fn("CAVE", land(40), "hoenn")
end
local oneRegion = env.regions
env.regions = function()
  return { { id = "kanto", game = "firered", family = "frlg" }, { id = "hoenn", game = "emerald", family = "rse" } }
end
local both = rows(1)
check(#both == 2 and both[1].region == "hoenn" and both[2].region == "kanto", "two caves of one name, one a region")
check(rows(20)[1].region == "hoenn", "roams in its region")
env.regions = function()
  return { { id = "johto", game = "emerald", family = "rse" }, { id = "hoenn", game = "emerald", family = "rse" } }
end
local roaming = 0
for _, own in ipairs(rows(20)) do roaming = roaming + (own.region == "johto" and 100 or own.region and 1 or 0) end
check(roaming > 0 and roaming < 100, "a region that plays by Hoenn's rules has not Hoenn's roamers")
check(#rows(24) == 1 and rows(24)[1].region == "johto" and rows(24)[1].name == "ALL OVER JOHTO", "but its own")
env.regions = oneRegion
found[9] = nil
check(rows(9)[1].name == "EGG OF #8", "nothing else: the egg")

-- Every source's icon exists, and every drawing is as wide as it says.
for _, list in pairs(Where.EXTRAS) do
  for _, extra in ipairs(list) do
    check(Marks.SOURCES[extra.icon] or Icons.WAYS[extra.icon], extra.names .. "'s icon " .. extra.icon)
  end
end
local function square(name, drawing, size)
  check(#drawing == size, name .. " has " .. size .. " rows")
  for i, row in ipairs(drawing) do check(#row == size, name .. " row " .. i) end
end
for name, rowsOf in pairs(Marks.TABS) do square(name, rowsOf, 9) end
for name, def in pairs(Marks.SOURCES) do
  square(name, def.rows, 12)
  for letter in table.concat(def.rows):gmatch("[^.]") do check(def.ink[letter], name .. " ink " .. letter) end
end

-- Facts.
check(Facts.height(19) == "6'03\"" and Facts.height(7) == "2'04\"", "heights: " .. Facts.height(19))
check(Facts.weight(520) == "114.6 lbs." and Facts.weight(1) == "0.2 lbs.", "weights: " .. Facts.weight(520))
check(Facts.gender(31) == "12.5% FEMALE" and Facts.gender(127) == "50% FEMALE" and Facts.gender(254) == "FEMALE"
  and Facts.gender(0) == "MALE" and Facts.gender(255) == "NO GENDER", "genders")
check(Facts.eggGroups(1, 14) == "MONSTER/DRAGON" and Facts.eggGroups(5, 5) == "FIELD", "egg groups")
local learned = Facts.moves({ learnset = function() return { { 22, 261 }, { level = 30, move = 53 } } end,
  Pokemon = { moveName = function(id) return "M" .. id end, battleMove = function(id)
    return id == 261 and { type = 10, power = 0, accuracy = 85 } or { type = 10, power = 90, accuracy = 0 }
  end } }, 38)
check(learned[1].level == 22 and learned[1].name == "M261" and not learned[1].power and learned[1].accuracy == 85
  and learned[2].level == 30 and learned[2].power == 90 and not learned[2].accuracy, "the moves env.learnset gives")
local lines = Facts.wrap("one two\nthree  four", 9, function(text) return #text end)
check(table.concat(lines, "|") == "one two|three|four", "wrap: " .. table.concat(lines, "|"))
t.finish()
