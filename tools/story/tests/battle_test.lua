-- The sturdy team, and the clock of a battle that stands still.
local t = dofile("tools/story/tests/kit.lua").new()
local Sturdy = require("tools.story.sturdy")
local Battles = require("tools.story.battles")

local function battle(turn)
  return { turn = turn, playerParty = { { hp = 1, maxHp = 50, status = "BRN", pp = { 0, 20 } } },
    foeParty = { { hp = 80 }, { hp = 0 } } }
end

local early, late = battle(4), battle(5)
Sturdy.refresh(early)
Sturdy.refresh(late)
local mon = early.playerParty[1]
t.equal(mon.hp, Sturdy.HP, "full HP")
t.equal(mon.maxHp, Sturdy.HP, "and a lot of it")
t.equal(mon.status, nil, "no status")
t.equal(mon.pp[1], Sturdy.PP, "an empty move can be used again")
t.equal(mon.pp[2], 20, "a full one keeps its PP")
t.equal(early.foeParty[1].hp, 80, "the foe is left alone at first")
t.equal(late.foeParty[1].hp, 1, "and cut short in a long battle")
t.equal(late.foeParty[2].hp, 0, "one that fainted stays so")
local wild = { hp = 70 }
Sturdy.refresh({ turn = 5, battlers = { [0] = { mon = mon }, { mon = wild } } })
t.equal(wild.hp, 1, "a wild one too, which is in no party")
t.equal(pcall(Sturdy.refresh, {}), true, "a battle with no parties yet")

local stats, healed = 0, false
Sturdy.restore({ {}, {} }, function() stats = stats + 1 end, function() healed = true end)
t.check(stats == 2 and healed, "their own stats after the battle, and healed")

local still = Battles.stillness()
t.equal(still(1, 3), 0, "a new battle")
t.equal(still(1, 3), 1, "nothing changed")
t.equal(still(1, 4), 0, "a new line")
t.equal(still(2, 4), 0, "a new turn")
t.finish()
