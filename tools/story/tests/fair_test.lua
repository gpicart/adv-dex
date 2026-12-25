-- The fair team: how it shares experience, picks moves and order, and what a
-- lost battle costs.
local t = dofile("tools/story/tests/kit.lua").new()
local Exp = require("tools.story.fair.exp")
local Levels = require("tools.story.fair.levels")
local Moveset = require("tools.story.fair.moveset")
local Order = require("tools.story.fair.order")
local Roster = require("tools.story.fair.roster")
local Trials = require("tools.story.fair.trials")

local function hundred(_, level) return level * 100 end
local function mon(level, more) return { level = level, exp = level * 100 + (more or 0) } end

local lead, other = mon(9), mon(5)
local rows = { { mon = lead, level = 7, exp = 700 }, { mon = other, level = 5, exp = 500 } }
local won = Exp.collect(rows)
t.equal(won, 200, "what the battle gave")
t.equal(lead.level, 7, "the lead is as it was")
Exp.share({ lead, other }, won, hundred)
t.equal(other.level, 7, "the lowest gets it first")
t.equal(lead.level, 7, "nobody else until it is level")
Exp.share({ lead, other }, 150, hundred)
t.equal(lead.level .. "/" .. other.level .. "/" .. other.exp, "8/7/750", "then in turns, and what is left counts")
local full = { mon(100) }
Exp.share(full, 500, hundred)
t.equal(full[1].level, 100, "nothing above level 100")

local FIRE, NORMAL, FLYING, GROUND = 10, 0, 2, 4
local known = {
  { id = 1, power = 40, type = NORMAL, accuracy = 100 }, { id = 2, power = 95, type = FIRE, accuracy = 100 },
  { id = 3, power = 40, type = FIRE, accuracy = 100 }, { id = 4, power = 0, type = NORMAL, accuracy = 100 },
  { id = 5, power = 100, type = GROUND, accuracy = 100 }, { id = 6, power = 70, type = NORMAL, accuracy = 100 },
}
local shape = { types = { FIRE, FIRE }, atk = 50, spa = 50 }
t.equal(table.concat(Moveset.pick(known, {}, shape), " "), "2 6 3 1",
  "one of each type, then the strongest; no Ground, none without power")
local cut = { id = 9, power = 50, type = FLYING, accuracy = 95 }
t.equal(table.concat(Moveset.pick(known, { cut }, shape), " "), "9 2 6 3", "the machines stay")
t.equal(#Moveset.pick({ known[4] }, {}, shape), 0, "nothing that hurts")

local best = { a = 1, b = 2, c = 1, foe = 1 }
local team = { { id = "a" }, { id = "b" }, { id = "c" } }
Order.sort(team, { { id = "foe" } }, function(who) return best[who.id] end)
t.equal(team[1].id .. team[2].id .. team[3].id, "bac", "the best against them first, the rest as they were")

t.equal(Trials.levels(1) .. Trials.levels(2) .. Trials.levels(3) .. Trials.levels(4), "0024",
  "two goes without training")

local story = {
  { id = "woods", badges = 0, team = "A 8", lost = {}, trained = 0, foe = 9 },
  { id = "gym", badges = 1, team = "A 15", lost = { "x", "y" }, trained = 2, foe = 14 },
  { id = "league", badges = 1, team = "A 40", lost = { "z" }, trained = 0, sturdy = 1, foe = 50 },
}
local at = Levels.byBadge(story)
t.equal(#at, 2, "one row a badge, and what came after")
t.equal(at[1].badge .. at[1].foe .. at[1].losses .. at[1].trained, "11422", "the sums up to the badge")
t.equal(at[2].badge .. at[2].sturdy[1], "after 1league", "what it could not win")
t.equal(#Levels.table({ { id = "woods" } }), 0, "no table for the sturdy team")

for _, game in ipairs({ "emerald", "ruby", "sapphire", "firered", "leafgreen" }) do
  local roster = Roster[game]
  t.check(#roster >= 4 and #roster <= 5 and roster.starter.species, "a team that fits a party in " .. game)
  for _, row in ipairs(roster) do
    for _, name in ipairs(row.machines or {}) do t.check(Roster.MACHINES[name], name .. " has its machine") end
  end
end
t.finish()
