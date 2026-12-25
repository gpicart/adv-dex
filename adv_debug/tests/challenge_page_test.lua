-- Advance Challenge's page: the choices put on the save and taken off, what
-- the AI chose, and the page's rows over stand-ins for the engine and the mod.
local Kit = dofile("adv_debug/tests/kit.lua")
local t = Kit.new()
local Setup, AiLog, ChallengePage = Kit.module("Setup"), Kit.module("AiLog"), Kit.module("ChallengePage")
local Menu, ChallengeMods = Kit.module("Menu"), Kit.module("ChallengeMods")

-- ------------------------------------------------------------ the save
local options = { difficulty = "normal", trainerDex = "regional", levelCap = "off" }
local spent, cap = { spent = 0, stalls = 0 }, 15
local function row(key, ...)
  local out = { key = key, label = key:upper(), values = {} }
  for i, value in ipairs({ ... }) do out.values[i] = { value, value:upper() } end
  return out
end
local exports = {
  Settings = { byKey = { difficulty = row("difficulty", "normal", "hard", "ultra"),
    trainerDex = row("trainerDex", "regional", "national") } },
  options = function() return { difficulty = options.difficulty, trainerDex = options.trainerDex } end,
  option = function(key) return options[key] end,
  setOption = function(key, value) options[key] = value end,
  LevelCap = { current = function() return cap end },
  spentStats = function() return spent end,
}
local held = { true, false, true }
local marks = { BADGES = 3 }
function marks.badge(_, i) return held[i] end
function marks.setBadge(_, i, on) held[i] = on end
function marks.badgeCount()
  local n = 0
  for _, on in ipairs(held) do if on then n = n + 1 end end
  return n
end
local function save()
  local out = { options.difficulty, options.trainerDex }
  for i, on in ipairs(held) do out[i + 2] = tostring(on) end
  return table.concat(out, " ")
end
local before = save()

local setup = Setup.new(marks, function() return exports end)
t.equal(setup:value("difficulty") .. setup:value("badges"), "normal2", "nothing chosen is the save's own")
local undo = setup:apply({ difficulty = "ultra", badges = 1 })
t.equal(save(), "ultra regional true false false", "what is chosen goes on, the first badges only")
undo()
t.equal(save(), before, "and off, badge by badge")
options.difficulty = "hard"
undo()
t.equal(options.difficulty, "hard", "only once")
options.difficulty = "normal"
local ok = pcall(setup.during, setup, { difficulty = "ultra", badges = 3 }, function() error("no") end)
t.check(not ok, "a failure is told")
t.equal(save(), before, "with everything back")

-- -------------------------------------------------------------- the AI
local answer
local BattleAi = { battleStart = function() end, chooseAction = function()
  spent.spent = spent.spent + 1
  return answer
end }
local log = AiLog.new({ BattleAi = BattleAi }, function() return exports end)
log:install()
local st = { turn = 1, enemy = { mon = { species = 74, hp = 5, maxHp = 20, moves = { 10, 11 } } },
  player = { mon = { species = 25, hp = 20, maxHp = 20 } }, foeParty = { { species = 74 }, { species = 95 } } }
answer = { kind = "move", slot = 2, scores = { 90, 104, 100, 100 } }
t.equal(BattleAi.chooseAction(st, 1), answer, "the engine gets its answer")
local turn = log.turns[1]
t.equal(turn.scores[2] .. " " .. turn.own.percent .. " " .. turn.foe.species, "104 25 25", "scores and both sides")
t.equal(table.concat(turn.rules, ","), "A move would do nothing", "the rule that spoke")
answer.scores[2] = 0
t.equal(turn.scores[2], 104, "a copy, not the engine's own")
answer = { kind = "switch", slot = 2 }
BattleAi.chooseAction(st, 1)
t.equal(log.turns[2].next.species, 95, "who a switch sends")
BattleAi.chooseAction({ wild = true }, 1)
t.equal(#log.turns, 2, "a wild one is not a trainer")
BattleAi.battleStart({ wild = true })
t.equal(#log.turns, 2, "nor does it clear the last one's")
local alone = AiLog.new({}, function() end)
t.equal(#alone:spoken(alone:counters()), 0, "without Advance Challenge no rule speaks")

-- ------------------------------------------------------------- the page
local fought, over = {}, nil
local menu = Menu.new({ open = function() end, close = function() end, sound = function() end,
  touch = function() end, leave = function() end })
local party = { { level = 5 }, { level = 40 }, { level = 1, isEgg = true } }
local constants = { trainers = { byId = { TRAINER_ = { [265] = "TRAINER_ROXANNE_1" } } },
  trainer_classes = { byId = { TRAINER_CLASS_ = { [1] = "TRAINER_CLASS_LEADER" } } } }
local seenTeam
local page = ChallengePage.new({
  menu = menu, marks = marks, log = log, exports = function() return exports end,
  parts = {
    Runtime = { getSession = function() return { party = party } end },
    Profile = { active = function() return { id = "emerald" } end },
    Constants = { of = function() return constants end },
    Pokemon = { name = function(id) return "MON" .. id end, moveName = function(id) return "M" .. id end,
      abilities = function() return { 1, 0 } end, abilityName = function() return "A" end },
    ModRuntime = { wantsHook = function() return false end },
    Trainers = { pack = function() return { trainers = { [265] = { class = 1, className = "LEADER", name = "ROXANNE",
        party = { { level = 15 } } } } } end,
      foeFromId = function()
        seenTeam = options.difficulty
        return { trainerName = "ROXANNE", party = { { species = 74, level = 12, moves = { 1 } } } }
      end },
  },
  world = { family = function() return "rse" end },
  catalog = { move = function(_, id) return "M" .. id end, item = function() return "Potion" end },
  mons = { setLevel = function(_, mon, level) mon.level = level end },
  fight = { trainer = function(_, id, opts)
    fought[#fought + 1] = id .. " " .. save()
    over = opts.onOver
    return true
  end },
})
menu:open()
menu:push(Kit.module("List").new({ title = "Tests", rows = function() return page.tests(exports) end }))
local function press(key) menu:handleInput(Kit.pad(key)) end
local function choose(label)
  for i, found in ipairs(menu:top().rows) do
    if found.label == label then
      menu:top():pick(i)
      press("a")
      return
    end
  end
  t.check(false, "a row " .. label)
end
choose("The same boss again")
t.equal(#fought, 0, "none to fight again yet")
choose("Fight a boss")
choose("DIFFICULTY")
choose("DIFFICULTY")
t.equal(menu:top().rows[1].value, "ULTRA", "A goes through the difficulties")
t.equal(save(), before, "the save waits")
menu:top():pick(5)
press("start")
t.equal(seenTeam, "ultra", "START builds the team as chosen")
t.equal(save(), before, "and puts the save back")
press("b")
menu:top():pick(5)
press("a")
t.equal(fought[1], "265 ultra regional true false true", "the boss is fought as chosen")
over("lose")
t.equal(save(), before, "until the battle ends")
choose("As in the save")
t.equal(menu:top().rows[1].value, "NORMAL", "the choices can be forgotten")
press("b")
t.equal(menu:top().rows[2].value, "Roxanne, lost", "it says how the last one went")
choose("The same boss again")
t.equal(fought[2], fought[1], "the same boss, as they were")
over("win")

choose("What the AI thought")
t.equal(menu:top().rows[1].value, "Sends Mon95", "the newest first")
menu:top():pick(2)
press("a")
t.equal(menu:top().rows[3].value .. menu:top().rows[3].colour, "104green", "the move it chose and its score")
press("b")
press("b")
t.equal(menu:top().rows[4].value, "Lv 15, LEVEL CAP is off", "the cap, also when it is off")
choose("Raise the party to it")
t.equal(party[1].level .. " " .. party[2].level .. " " .. party[3].level, "15 40 1", "up to it, never down, no Egg")
cap = nil
menu:top():refresh()
choose("Raise the party to it")
t.check(menu:top().note:find("no cap"), "none after the League")

-- ------------------------------------------------- the pack in its parts
local function part(places, more)
  local out, values = more or {}, {}
  out.Settings = { ROWS = {} }
  for key, place in pairs(places) do
    local entry = row(key, "off", "on")
    entry.place, values[key] = place, "off"
    table.insert(out.Settings.ROWS, entry)
  end
  out.option = function(key) return values[key] end
  out.setOption = function(key, value) values[key] = value end
  return { exports = out }
end
local parts = {
  adv_exp = part({ levelCap = 7 }, { LevelCap = { current = function() return 20 end } }),
  adv_scaling = part({ levelScaling = 4, rematch = 10 }),
  adv_difficulty = part({ difficulty = 2 }, { spentStats = function() return "spent" end }),
  adv_challenge = { exports = {} },
}
local function labels(rows)
  local out = {}
  for i, found in ipairs(rows) do out[i] = found.label end
  return table.concat(out, ",")
end
local function with(...)
  local there = {}
  for _, id in ipairs({ ... }) do there[id] = parts[id] end
  return ChallengeMods.exports(function(id) return there[id] end)
end
local all = with("adv_challenge", "adv_exp", "adv_scaling", "adv_difficulty")
t.equal(labels(all.Settings.ROWS), "DIFFICULTY,LEVELSCALING,LEVELCAP,REMATCH",
  "every part's options, in the page's order")
all.setOption("rematch", "on")
t.equal(parts.adv_scaling.exports.option("rematch") .. all.options().rematch, "onon", "each goes to its own mod")
t.equal(all.spentStats(), "spent", "and what else a part answers")
t.equal(#page.tests(all), 5, "every test")
t.equal(labels(page.tests(with("adv_exp"))), "Level cap now,Raise the party to it", "Advance Exp alone has the cap")
t.equal(labels(page.tests(with("adv_difficulty"))), "Fight a boss,The same boss again,What the AI thought",
  "Advance Difficulty alone, the bosses")
t.equal(#page.tests(with("adv_scaling")), 0, "Advance Scaling alone, its options only")
t.equal(with("adv_challenge"), nil, "the pack alone has no page")
t.finish()
