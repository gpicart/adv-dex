-- The DexNav's call and chain (src/Call.lua, Chain.lua, ChainShiny.lua): run
-- from the repository's root with luajit adv_dexnav/tests/chain_test.lua.
package.path = "./?.lua;" .. package.path
local Call = require("adv_dexnav.src.Call")
local Chain = require("adv_dexnav.src.Chain")
local ChainShiny = require("adv_dexnav.src.ChainShiny")
local Kit = require("shared.tests.kit")
local t = Kit.new()
local check = t.check

local function around(change)
  local out = { canFight = true, swimming = false, canFish = false, rock = false, smash = false, rods = {} }
  for key, value in pairs(change or {}) do out[key] = value end
  return out
end
for _, case in ipairs({
  { "land", {}, nil }, { "cave", {}, nil }, { "floor", { swimming = true }, "foot" },
  { "land", { canFight = false }, "party" }, { "water", {}, "surf" }, { "water", { swimming = true }, nil },
  { "old", {}, "rod" }, { "old", { rods = { old = true } }, "water" },
  { "good", { rods = { old = true }, canFish = true }, "rod" },
  { "super", { rods = { super = true }, canFish = true }, nil },
  { "rocks", {}, "rock" }, { "rocks", { rock = true }, "smash" }, { "rocks", { rock = true, smash = true }, nil },
}) do
  local why = Call.refusal(case[1], around(case[2]))
  check(why == case[3] and (why == nil or Call.REFUSALS[why]), ("%s: %s"):format(case[1], tostring(why)))
end
local row = { species = 7, min = 5, max = 8 }
check(Call.encounter(row, function() return 0 end).level == 5
  and Call.encounter(row, function(n) return n - 1 end).level == 8, "a call's level is one of its row's")

local chain = Chain.after(nil, 7, "win", "A")
chain = Chain.after(chain, 7, "catch", "A")
check(chain.count == 2, "a win and a catch count")
check(Chain.after(chain, 8, "win", "A").count == 1, "another species starts again")
check(Chain.after(chain, 7, "win", "B").count == 1, "so does another map")
check(Chain.after(chain, 7, "run", "A") == nil and Chain.after(chain, 7, "lose", "A") == nil,
  "running or losing ends it")
check(Chain.after({ species = 7, map = "A", count = 999 }, 7, "win", "A").count == 999, "it stops at 999")

for _, case in ipairs({ { 0, 0, 0 }, { 4, 0, 0 }, { 5, 1, 1 }, { 9, 1, 1 }, { 10, 2, 2 }, { 14, 2, 2 }, { 15, 3, 3 },
  { 19, 3, 3 }, { 20, 3, 4 }, { 30, 3, 6 }, { 34, 3, 6 }, { 35, 3, 7 }, { 500, 3, 7 } }) do
  local bonus = Chain.bonus(case[1])
  check(bonus.perfect == case[2] and bonus.rolls == case[3] and bonus.eggMove == (case[1] >= 20),
    "bonus at " .. case[1])
end
local ivs, perfect = Chain.ivs(3, function() return 0 end), 0
for _, name in ipairs(Chain.IVS) do if ivs[name] == 31 then perfect = perfect + 1 end end
check(perfect == 3, "three perfect IVs, all different")

local function first() return 0 end
check(table.concat(Chain.withEggMove({ 1, 2, 3, 4 }, { 2, 9 }, first), " ") == "1 2 3 9",
  "an egg move takes the fourth place")
check(table.concat(Chain.withEggMove({ 1 }, { 9 }, first), " ") == "1 9", "or the first free one")
check(Chain.withEggMove({ 1 }, { 1 }, first) == nil and Chain.withEggMove({ 1 }, nil, first) == nil, "none to learn")

-- The wrap, on a stand-in for the engine.
local on, seen, handlers = true, nil, {}
local Bridge = { start = function(_, _, encounter) seen = encounter; return true end }
-- As adv_challenge's WILD SCALING does, when `raise` says so.
local raise = false
function Bridge.startWild(mod, game, encounter, opts)
  if raise then encounter.species, encounter.level, encounter.moves = 8, 40, nil end
  return Bridge.start(mod, game, encounter, opts)
end
local events = { on = function(_, name, fn) handlers[name] = fn end }
local bucket = Kit.bucket()
local installed = Chain.install(Bridge, events, bucket, {
  on = function() return on end, map = function() return "A" end, random = first,
  moves = function(species) return { species, 2, 3, 4 } end, eggMoves = function() return { 9 } end,
  rolledSpecies = function(encounter) return encounter.personality == 77 and 7 or nil end,
})
local function fight(encounter, result, opts)
  Bridge.startWild(nil, nil, encounter, opts)
  handlers["battle.ended"]({ result = result })
  return seen
end
for _ = 1, 20 do fight({ species = 7, level = 5 }, "win") end
check(installed.count(7) == 20 and installed.count(8) == 0, "twenty in a row")
local best = fight({ species = 7, level = 5 }, "catch")
check(best.ivs and best.moves[4] == 9 and best.shinyRolls == 4, "the next one has it all")
check(installed.rolls(7) == 4 and installed.rolls(8) == 0, "its rolls, for one seen on the map")
raise = true
best = fight({ species = 7, level = 5 }, "win")
check(best.moves[1] == 8 and best.moves[4] == 9 and installed.count(7) == 22,
  "raised and evolved on the way: its new moves, the egg move and the same chain")
raise = false
best = fight({ species = 8, level = 40, personality = 77 }, "win")
check(best.moves[1] == 8 and best.shinyRolls == 4 and installed.count(7) == 23, "evolved on the map: the same chain")
installed.set(7, 22)
check(fight({ species = 7, roamer = true }, "win").ivs == nil and installed.count(7) == 22,
  "a roaming one is left alone")
fight({ species = 7 }, "win", { frontier = true })
check(installed.count(7) == 22, "the Battle Frontier's too")
handlers["battle.ended"]({ result = "lose" })
check(installed.count(7) == 22, "a trainer's battle changes nothing")
handlers["map.entered"]({ mapId = "A" })
check(installed.count(7) == 22, "loading the save on its map keeps it")
handlers["map.entered"]({ mapId = "B" })
check(bucket.data.chain == nil, "another map ends it")
installed.set(7, 5000)
check(installed.count(7) == Chain.MAX_COUNT and bucket.data.chain.map == "A", "a test's number, up to the most")
installed.set(7, 0)
check(bucket.data.chain == nil, "0 ends it")
on = false
check(fight({ species = 7, level = 5 }, "win").shinyRolls == nil and installed.count(7) == 0
  and installed.rolls(7) == 0, "off: nothing counts")

-- The shiny rolls without Advance Shiny.
local lone, asked, onMap = true, nil, false
local Plain = { startWild = function(_, _, encounter) return encounter end }
local maker = { session = function() return "save" end }
function maker.roll(_, species, _, rolls)
  asked = species .. "x" .. rolls
  return 99
end
ChainShiny.install(Plain, ChainShiny.roll(maker), function() return lone end, function() return onMap end)
check(Plain.startWild(nil, nil, { species = 7, shinyRolls = 3 }).personality == 99 and asked == "7x3", "it rolls them")
check(Plain.startWild(nil, nil, { species = 7, shinyRolls = 0 }).personality == nil, "none to roll")
onMap = true
check(Plain.startWild(nil, nil, { species = 7, shinyRolls = 3 }).personality == nil, "rolled on the map")
onMap, lone = false, false
check(Plain.startWild(nil, nil, { species = 7, shinyRolls = 3 }).personality == nil, "Advance Shiny's to roll")

t.finish()
