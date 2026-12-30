-- The map's Pokemon with WILD SCALING (src/Scaled.lua) and the calls of one
-- it evolved (src/Call.lua).  Run from the repository's root with
-- luajit adv_dexnav/tests/scaled_test.lua.
package.path = "./?.lua;" .. package.path
local Scaled = require("adv_dexnav.src.Scaled")
local Call = require("adv_dexnav.src.Call")
local Ways = require("shared.Ways")
local t = require("shared.tests.kit").new()
local check = t.check
local function near(a, b) return math.abs(a - b) < 1e-6 end

local MAREEP, FLAAFFY, RATTATA = 179, 180, 19
-- MAREEP evolves at 15 as raised; everybody goes up 10.
local function raise(species, level)
  level = level + 10
  if species == MAREEP and level >= 15 then species = FLAAFFY end
  return species, level
end
local function row(species, share, slots, more)
  local out = { species = species, share = share, slots = slots, min = slots[1].min, max = slots[#slots].max }
  for key, value in pairs(more or {}) do out[key] = value end
  return out
end
local function one(rows) return { { key = "land", label = "GRASS", rows = rows } } end
local function by(ways)
  local out, sum = {}, 0
  for _, r in ipairs(ways[1].rows) do out[r.species], sum = r, sum + r.share end
  return out, sum
end

local plain = one({ row(MAREEP, 100, { { min = 3, max = 6, odds = 100 } }) })
check(Scaled.ways(plain, nil, Ways.byShare) == plain, "WILD SCALING off: the game's own")

local ways = Scaled.ways(one({
  row(RATTATA, 70, { { min = 4, max = 4, odds = 70 } }, { side = "night", day = 60, night = 80 }),
  row(MAREEP, 30, { { min = 3, max = 6, odds = 20 }, { min = 8, max = 8, odds = 10 } }, { day = 40, night = 20 }),
}), raise, Ways.byShare)
local rows, sum = by(ways)
check(near(sum, 100) and ways[1].key == "land" and ways[1].label == "GRASS", "the shares are still 100")
check(near(rows[FLAAFFY].share, 20) and near(rows[MAREEP].share, 10), "a MAREEP that evolves at some levels is split")
check(rows[FLAAFFY].min == 15 and rows[FLAAFFY].max == 18 and rows[MAREEP].min == 13 and rows[MAREEP].max == 14,
  "each with the levels it fights at")
check(rows[FLAAFFY].base == MAREEP and rows[FLAAFFY].lives == MAREEP, "FLAAFFY's base lives there")
check(rows[MAREEP].base == nil and rows[RATTATA].base == nil, "who did not evolve has none")
check(rows[RATTATA].side == "night" and near(rows[RATTATA].night, 80) and near(rows[FLAAFFY].day, 40 * 2 / 3),
  "the hour's marks and shares go on")

rows = by(Scaled.ways(one({
  row(FLAAFFY, 60, { { min = 20, max = 20, odds = 60 } }),
  row(MAREEP, 40, { { min = 9, max = 9, odds = 40 } }, { guest = true }),
}), raise, Ways.byShare))
local joined = rows[FLAAFFY]
check(near(joined.share, 100) and joined.min == 19 and joined.max == 30, "with its own FLAAFFY, one row")
check(joined.lives == FLAAFFY and joined.base == MAREEP and not joined.guest, "most are its own; the base is there")

local function low() return 0 end
local function high(n) return n - 1 end
local called = Call.encounter(joined, high)
check(called.species == FLAAFFY and called.level == 20 and not called.keepSpecies, "A: one of those that live there")
called = Call.base(joined, high)
check(called.species == MAREEP and called.level == 9 and called.keepSpecies, "SELECT: its base, that will not evolve")
rows = by(ways)
called = Call.encounter(rows[FLAAFFY], low)
check(called.species == MAREEP and raise(called.species, called.level) == FLAAFFY, "A goes in as rolled, and evolves")
check(Call.encounter(rows[FLAAFFY], high).level == 8, "at any of its levels")
t.finish()
