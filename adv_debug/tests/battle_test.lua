-- The Battle page: who is listed and how, what comes back after a battle,
-- when one can start, and the wild Pokemon made to measure.
local Kit = dofile("adv_debug/tests/kit.lua")
local t = Kit.new()
local Rosters, Snapshot, Fight, Wild, List = Kit.module("Rosters"), Kit.module("Snapshot"), Kit.module("Fight"),
  Kit.module("Wild"), Kit.module("List")

-- ------------------------------------------------------------ the lists
local function trainer(id, const, class, name, top, more)
  local out = { id = id, const = "TRAINER_" .. const, classConst = "TRAINER_CLASS_" .. class,
    className = class:gsub("_", " "), name = name, count = 3, top = top, double = false }
  for k, v in pairs(more or {}) do out[k] = v end
  return out
end
local bosses, others = Rosters.group({
  trainer(0, "NONE", "PKMN_TRAINER", "", 0, { count = 0 }),
  trainer(261, "SIDNEY", "ELITE_FOUR", "SIDNEY", 49),
  trainer(265, "ROXANNE_1", "LEADER", "ROXANNE", 15),
  trainer(269, "NORMAN_1", "LEADER", "NORMAN", 31),
  trainer(268, "FLANNERY_1", "LEADER", "FLANNERY", 29),
  trainer(770, "ROXANNE_2", "LEADER", "ROXANNE", 32, { double = true }),
  trainer(521, "BRENDAN_ROUTE_110_MUDKIP", "PKMN_TRAINER", "BRENDAN", 20),
  trainer(853, "BRENDAN_PLACEHOLDER", "RS_PROTAG", "BRENDAN", 5),
  trainer(10, "GRUNT_AQUA_HIDEOUT_1", "TEAM_AQUA", "GRUNT", 32),
  trainer(11, "MARIELA", "LASS", "MARIELA", 5),
}, { family = "rse" })
local seen = {}
for i, boss in ipairs(bosses) do seen[i] = boss.label end
t.equal(table.concat(seen, ","), "Roxanne,Flannery,Norman,Sidney,Brendan", "bosses by kind, then by level")
t.equal(#bosses[1].battles, 2, "a leader's battles go together")
t.equal(bosses[1].battles[2].label, "Roxanne 2", "and are told apart by number")
t.equal(bosses[1].battles[2].double, true, "a double one says so")
t.equal(bosses[5].battles[1].label, "Route 110 Mudkip", "or by place")
t.equal(others[1].label, "Lass", "the other classes by name")
t.equal(others[2].battles[1].label, "Grunt Hideout 1", "the class is not said again")
t.equal(Rosters.battleLabel(trainer(1, "AMY_AND_LIV_2", "TWINS")), "Amy & Liv 2", "a pair")
t.equal(Rosters.size({ top = 5, count = 1 }), "Lv 5, 1 mon", "one Pokemon")

bosses, others = Rosters.group({
  trainer(25, "ELITE_FOUR_SIDNEY", "RS_ELITE_FOUR", "SIDNEY", 5),
  trainer(329, "RIVAL_ROUTE22_EARLY_SQUIRTLE", "RIVAL_EARLY", "TERRY", 9),
  trainer(426, "RIVAL_SS_ANNE_SQUIRTLE", "RIVAL_LATE", "TERRY", 20),
  trainer(438, "CHAMPION_FIRST_SQUIRTLE", "CHAMPION", "TERRY", 63),
}, { family = "frlg", rival = "BLUE" })
t.equal(#others, 0, "Ruby's trainers left in FireRed are not listed")
t.equal(bosses[1].kind .. " " .. bosses[1].label, "Champion Blue", "the rival by the player's name for them")
t.equal(#bosses[2].battles, 2, "early and late together")
t.equal(bosses[2].battles[2].label, "SS Anne Squirtle", "with the place")

-- ------------------------------------------------------------ what comes back
local function game()
  local session = { money = 3000, party = { { hp = 20, moves = { 1 }, evs = { atk = 0 } } },
    bag = { pockets = { ITEMS = { { id = 13, qty = 2 } } } }, dex = { seen = { [1] = true } }, playTime = 1 }
  return session, { flags = { a = true }, vars = {} }
end
local function battle(session, store)
  session.money, session.playTime, session.gameStats = 9, 2, { 1 }
  session.party[1].hp, session.party[1].moves[1], session.party[1].evs.atk = 1, 5, 9
  session.bag.pockets.ITEMS[1] = nil
  session.dex.seen[2] = true
  store.flags.a, store.flags.b, store.vars.x = nil, true, 1
end
local session, store = game()
local mon, bag, snap = session.party[1], session.bag, Snapshot.take(session, store)
battle(session, store)
Snapshot.restore(snap, session, store)
t.equal(session.money, 3000, "the money")
t.check(session.party[1] == mon and session.bag == bag, "the same tables, for whoever holds them")
t.equal(mon.hp .. "," .. mon.moves[1] .. "," .. mon.evs.atk, "20,1,0", "the Pokemon")
t.equal(session.bag.pockets.ITEMS[1].qty, 2, "the bag")
t.equal(session.dex.seen[2], nil, "the Pokedex")
t.equal(session.gameStats, nil, "a table that was not there")
t.check(store.flags.a and not store.flags.b and not store.vars.x, "flags and variables")
t.equal(session.playTime, 2, "the played time goes on")

session, store = game()
snap = Snapshot.take(session, store)
battle(session, store)
session.party[2] = { hp = 7 }
Snapshot.restore(snap, session, store, true)
t.equal(session.party[2] and session.party[2].hp, 7, "a caught Pokemon stays")
t.equal(session.dex.seen[2], true, "and its page")
t.equal(session.party[1].hp, 20, "the rest goes back")
snap = Snapshot.take(session, store)
session.party[3] = {}
Snapshot.restore(snap, session, store)
t.equal(#session.party, 2, "nothing else joins the party")

-- ------------------------------------------------------------ starting one
t.check(Fight.problem({}), "no party, no battle")
t.check(Fight.problem({ { hp = 0 }, { hp = 5, isEgg = true } }), "nor with only the fainted and Eggs")
t.equal(Fight.problem({ { hp = 5 } }), nil, "one is enough")
t.check(Fight.problem({ { hp = 5 } }, true), "but not for a double battle")

session, store = game()
local sent, log, over = nil, {}, nil
local function note(text) return function() log[#log + 1] = text end end
local menu = { env = { touch = note("touch") }, leave = note("leave") }
local fight = Fight.new({ menu = menu, log = note("failed"), parts = {
  Runtime = { getSession = function() return session end }, Space = { getStore = function() return store end },
  Trainers = { foeFromId = function(id) return id == 7 and { doubleBattle = false } or nil end,
    dialogs = function() return { defeat = "Ow" } end },
  BattleBridge = { start = function(_, _, _, opts) sent = opts log[#log + 1] = "start" return true end },
} })
fight:trainer(7, { onOver = function(result) over = result .. " " .. session.money end })
t.equal(table.concat(log, ","), "touch,leave,start", "the save's copy, out of the menus, the battle")
t.equal(sent.noWhiteout, true, "a loss does not black out")
t.equal(sent.trainerId .. sent.defeatText, "7Ow", "the engine knows whose battle it is")
session.money = 1
sent.done("lose")
t.equal(over, "lose 3000", "the caller hears after the game is back")
fight.keep = true
fight:trainer(7)
fight.keep = false
session.money = 1
sent.done("win")
t.equal(session.money, 1, "with `keep`, as it was at the start, nothing goes back")
t.check(not pcall(fight.trainer, fight, 8), "a trainer that is not there")
session.party[1].hp = 0
log = {}
t.check(not pcall(fight.trainer, fight, 7) and #log == 0, "a party that cannot fight touches nothing")

-- ------------------------------------------------------------ the wild one
for _, low in ipairs({ 0, 1234, 65535 }) do
  local personality = Wild.shinyPersonality(20731, 36652, function() return low end)
  t.check(bit.bxor(20731, 36652, math.floor(personality / 65536), personality % 65536) < 8, "shiny from " .. low)
  t.check(personality >= 0 and personality < 2 ^ 32, "and a personality")
end

-- ------------------------------------------------------------ START on a row
local started
local page = List.new({ title = "x", onStart = function(_, row) started = row.label end,
  rows = function() return { { label = "one" } } end })
t.equal(page:keys(function(key) return key == "start" end), true, "START does something")
t.equal(started, "one", "on the picked row")
t.finish()
