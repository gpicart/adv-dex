-- Advance Moves' page: its options as the engine keeps them, the foes to
-- hit, a show of animations step by step, and the page's rows over
-- stand-ins for the engine and the mod.
local Kit = dofile("adv_debug/tests/kit.lua")
local t = Kit.new()
local ModOptions, Dummies = Kit.module("ModOptions"), Kit.module("Dummies")
local AnimShow, MovesPage, Menu = Kit.module("AnimShow"), Kit.module("MovesPage"), Kit.module("Menu")
local ModPage = Kit.module("ModPage")

-- ----------------------------------------------------------- the options
local stored = {}
local loader = { optionSchemas = { adv_split = {
  { key = "split", type = "toggle", label = "SPLIT", default = true },
}, adv_movesets = {
  { key = "movedata", type = "choice", label = "MOVE DATA", default = "modern",
    choices = { { "MODERN", "modern" }, { "ORIGINAL", "original" } } },
} } }
local input = { key = nil, wasPressed = function(self, key) return self.key == key end }
local Runtime = { _game = { mods = loader, input = input } }
local OWNER = { split = "adv_split", movedata = "adv_movesets" }
local ManagerState = {
  optionValue = function(self, id, row)
    assert(self.game == Runtime._game and id == OWNER[row.key])
    if stored[row.key] == nil then return row.default end
    return stored[row.key]
  end,
  setOption = function(_, id, key, value)
    assert(id == OWNER[key])
    stored[key] = value
  end,
}
local options = ModOptions.new({ Runtime = Runtime, ManagerState = ManagerState },
  { "adv_split", "adv_items", "adv_movesets" }, { movedata = true })
t.equal(options.options().split, true, "an option nobody changed has its default")
options.setOption("split", false)
t.equal(options.options().split, false, "off is not the same as never changed")
t.equal(options.Settings.ROWS[1].values[2][2], "OFF", "a toggle has two values")
t.equal(options.Settings.ROWS[2].values[1][2], "MODERN", "a choice has the mod's")
t.check(options.note("movedata") and not options.note("split"), "only the ones read at the start say so")

-- ------------------------------------------------------------ the foes
for _, level in ipairs({ 1, 50, 100 }) do
  local wall, sponge = Dummies.make("defense", level), Dummies.make("special", level)
  t.check(wall.defense >= 2 * wall.spDef - 10 and wall.defense > wall.spDef, "high Defense at level " .. level)
  t.check(sponge.spDef > sponge.defense, "high Sp. Def at level " .. level)
  t.equal(wall.hp, wall.maxHp, "with all its HP")
end
local pair = Dummies.pair(50, { trainerPic = 3, trainerClass = 7 })
t.equal(#pair.party .. pair.trainerPic .. pair.trainerClass, "237", "two, behind a trainer's picture and class")

-- ------------------------------------------------------------- the show
local played, said, aborted, busy, turned = {}, {}, nil, false, 0
local places = { [0] = { visible = false, ox = 104 }, { visible = true, ox = 0 } }
local Battle = { _phase = "intro", update = function() end }
function Battle.isActive() return not aborted end
function Battle.abort(result) aborted = result end
local BattleUi = { pump = function() return true end, pushTimed = function(text) said[#said + 1] = text end }
local show = AnimShow.new({ Runtime = Runtime, Battle = Battle, BattleUi = BattleUi,
  BattleAnim = { present = function(battler) return places[battler] end,
    busy = function() return busy end, launchMove = function(id, opts)
    played[#played + 1] = id .. opts.attackerSide .. opts.turn
  end },
  Message = { isWaiting = function() return true end, advance = function() turned = turned + 1 end } })
show:install()
Battle.update()
t.equal(Battle._phase, "intro", "another battle is left alone")
show:play({ { id = 7, name = "TRIPLE AXEL", times = 2 }, { id = 8, name = "HEX" } })
for _ = 1, AnimShow.READ_FRAMES do Battle.update() end
t.equal(turned, 1, "the battle's first messages go on by themselves")
Battle._phase = "command"
Battle.update()
t.equal(Battle._phase .. BattleUi._mode, AnimShow.PHASE .. "none", "the show takes the first turn")
busy = true
Battle.update()
t.equal(#played, 0, "one thing at a time")
busy = false
for _ = 1, 20 do Battle.update() end
t.equal(table.concat(played, " "), "7player0 7player1 7enemy0 7enemy1 8player0 8enemy0", "from both, once a hit")
t.equal(table.concat(said, ","), "TRIPLE AXEL,HEX", "each with its name")
t.check(places[0].visible and places[0].ox == 0, "one that left is back for the next")
t.equal(aborted, "run", "and the battle ends by itself")
aborted, played, Battle._phase, input.key = nil, {}, "command", "b"
show:play({ { id = 7, name = "TRIPLE AXEL" } })
Battle.update()
t.equal(aborted and #played, 0, "B ends it before")

-- ------------------------------------------------------------- the page
local left, flags, bag, warped, fought = 0, {}, {}, nil, nil
local menu = Menu.new({ open = function() end, close = function() end, sound = function() end,
  touch = function() end, leave = function() left = left + 1 end })
local lead = { species = 4, level = 30, hp = 9, moves = { 1, 2, 3, 4 } }
local small = { species = 5, level = 5, hp = 9, moves = { 1 } }
Runtime.getSession = function() return { party = { lead, small }, bag = bag } end
local maps = { EM_LAVENDER_POKEMON_CENTER_1F = {}, EM_LEAGUE = {}, EM_OTHER = {} }
local exports = {
  NewMoves = { byNumber = { [355] = { effect = "DOUBLE_HIT" } } },
  machines = { [751] = {}, [752] = {} }, Items = { BY_NUMBER = { [700] = "BAND" } },
  Tutors = { ROWS = { { badges = 0, moves = { "A" } }, { badges = 3, moves = { "B", "C" } } },
    at = function(id) return ({ EM_LAVENDER_POKEMON_CENTER_1F = { 1, 11, 5 }, EM_LEAGUE = { 2, 6, 4 } })[id] end },
}
local env = {
  menu = menu, nameOf = function(mon) return mon == lead and "Lead" or "Small" end, show = show,
  parts = {
    Runtime = Runtime, ManagerState = ManagerState,
    Pokemon = { moveName = function(id) return "M" .. id end, battleMove = function() return { power = 60 } end,
      knowsMove = function(mon, id) for _, m in ipairs(mon.moves) do if m == id then return true end end end },
    Bag = { has = function(b, id) return b[id] ~= nil end, add = function(b, id) b[id] = 1 return true end },
    Space = { getStore = function() return flags end },
    Flags = { setBadge = function(store, badge, on) store[badge] = on end },
    Map = {},
    Trainers = { foeFromId = function() return { trainerPic = 1 } end },
  },
  catalog = { move = function(_, id) return "M" .. id end,
    allMoves = function() return { { id = 1, label = "Old" }, { id = 355, label = "New" } } end,
    learnedMoves = function(_, species) return species == 5 and { { id = 355 } } or {} end },
  mons = { setMove = function(_, mon, slot, id)
    if mon.moves[slot] == id then return false, "it knows that move" end
    mon.moves[slot] = id
    return true
  end },
  world = { regions = { added = function() end }, maps = function() return maps end, nameOf = tostring,
  tabKey = function() return "L/R" end,
    warp = function(...) warped = table.concat({ ... }, " ") end },
  fight = { start = function(_, foe, opts) fought = { foe = foe, opts = opts } return true end },
}
-- The parts apart, and the pack itself with nothing in it.
local mods = { adv_moves = { exports = {} },
  adv_movesets = { exports = { NewMoves = exports.NewMoves, machines = exports.machines, Tutors = exports.Tutors } },
  adv_items = { exports = { Items = exports.Items } } }
ModPage.install(menu, function(id) return mods[id] end, function() end, MovesPage.new(env))
local function press(key) menu:handleInput(Kit.pad(key)) end
local function choose(label)
  for i, row in ipairs(menu:top().rows) do
    if row.label == label then
      menu:top():pick(i)
      press("a")
      return row
    end
  end
  t.check(false, "a row " .. label)
end
menu:open()
choose("Advance Moves")
stored = {}
menu:top():refresh()
choose("SPLIT")
t.equal(stored.split, false, "an ON option goes OFF")
choose("SPLIT")
t.equal(stored.split, true, "and back")
choose("MOVE DATA")
t.check(menu:top().note, "one read at the start says so")
press("select")

choose("Teach a new move")
t.equal(#menu:top().rows, 1, "only the mod's moves")
choose("New")
t.equal(menu:top().rows[1].value .. "/" .. menu:top().rows[2].value, "Does not learn it/Learns it", "who learns it")
choose("Small")
t.equal(small.moves[2], 355, "to a free place")
choose("Lead")
choose("M3")
t.equal(table.concat(lead.moves, ","), "1,2,355,4", "or over the one picked")
t.equal(menu:top().note, "Lead knows M355", "and it is said")
press("b")
press("b")

choose("Every new TM")
choose("Every new item")
t.check(bag[751] and bag[752] and bag[700], "the TMs and items")
t.equal(menu:top().rows[2].value, "2 of 2", "counted")

choose("Go to a tutor")
t.equal(#menu:top().rows, 2, "the maps with a tutor")
menu:top():pick(2)
press("a")
t.equal(warped, "EM_LEAGUE 6 5 up", "in front of the one at the League")
t.check(flags[1] and flags[3] and not flags[4], "with the badges it asks for and no more")
t.equal(MovesPage.tutors(exports.Tutors, maps)[1].facing, "right", "beside the one in a Pokemon Center")

-- Mr. EV's family: a place, and one more with another region.
local forgot, own, regions = 0, {}, nil
local family = { training = { forget = function() forgot = forgot + 1 end,
  Family = { BADGES = 3, wallAt = function(id) return id:find("_FAMILY$") and 13 end } } }
maps.EM_FAMILY, maps.FR_FAMILY = {}, {}
env.world.regions.list = function() return regions end
regions = { { owns = function(id) return id:find("^EM_") end } }
flags = {}
local function meet(row)
  for _, there in ipairs(MovesPage.rows(env, family)) do
    if there.label == "Meet Mr. EV's family" then there.action() end
  end
  local count = #menu:top().rows
  menu:top():pick(row)
  press("a")
  return count
end
t.equal(meet(1), 1, "one place in a game of one region")
t.equal(warped, "EM_FAMILY 7 8 up", "at the door")
t.check(flags[3] and not flags[4] and forgot == 1, "with three badges, not met yet")
env.parts.Map.current = "EM_FAMILY"
warped = nil
meet(1)
t.check(not warped and forgot == 2 and menu:top().note:find("come in again"), "already there: for the next time in")
press("b")
regions[2] = { owns = function(id) return id:find("^FR_") end, setBadge = function(n, on) own[n] = on end }
env.world.regions.added = function(id) return regions[2].owns(id) and regions[2] or nil end
t.equal(meet(2), 2, "one in each region")
t.equal(warped, "FR_FAMILY 7 8 up", "the other region's")
t.check(own[3] and not own[4], "with badges of its own")

local page = MovesPage.new(env)
local function rowOf(label)
  for _, row in ipairs(page.tests(exports)) do if row.label == label then return row end end
end
rowOf("Foe of high Sp. Def").action()
t.equal(fought.foe.level, 30, "a foe of the lead's level")
t.check(fought.opts.wild, "to run from")
rowOf("Double battle").action()
t.equal(#fought.foe.party, 2, "two in the double battle")
rowOf("See animations").action()
t.equal(menu:top().rows[1].value, 1, "how many there are in a row")
press("a")
t.equal(#show.steps, 5, "a name and two hits from each side")
fought.opts.onOver()
t.equal(show.steps, nil, "nothing left for the next battle")
env.fight.start = function() error("no Pokemon that can fight", 0) end
press("a")
t.equal(show.steps, nil, "nor when it cannot start")
t.check(menu:top().note:find("no Pokemon"), "and it says why")

-- -------------------------------------------------- a part without others
local MovesMods = Kit.module("MovesMods")
local function labels(found)
  local all = MovesMods.exports(function(id) return found[id] and { exports = found[id] } end)
  local out = {}
  for i, row in ipairs(all and page.tests(all) or {}) do out[i] = row.label end
  return #out, table.concat(out, ",")
end
t.equal((labels({ adv_moves = {} })), 0, "the pack alone has nothing to test")
local count, names = labels({ adv_items = { Items = exports.Items } })
t.check(count == 5 and names:find("Every new item") and not names:find("TM"), "Advance Items alone: " .. names)
t.equal((labels({ adv_split = { enabled = function() end } })), 4, "Advance Split alone: the battles")
page.tests({})[1].action()
t.equal(menu:top().rows[1].label, "Old", "without new moves, the game's animations")
local split, one = function() end, function() end
local all = MovesMods.exports(function(id)
  return ({ adv_split = { exports = { enabled = split } }, adv_moves = { exports = { enabled = one } } })[id]
end)
t.equal(all.enabled, split, "a part answers before Advance Moves")
t.finish()
