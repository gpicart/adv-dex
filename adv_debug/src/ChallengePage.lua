-- Advance Challenge's page, with what the installed parts of the pack have
-- (src/ChallengeMods.lua): a boss under the difficulty, badges and trainer
-- Pokedex chosen here, the same boss again, the level cap, and what the AI
-- thought.
local MODULE = ...
local function own(name) return require((MODULE:gsub("ChallengePage$", name))) end
local List, Number, Names = own("List"), own("Number"), own("Names")
local Battle, Rosters, Team, Setup, Marks = own("Battle"), own("Rosters"), own("Team"), own("Setup"), own("Marks")

local ChallengePage = {}

ChallengePage.ORDER = 71
ChallengePage.BOSS_HINT = "A: fight   START: team   B: back"

-- ------------------------------------------------------------ the bosses

-- Fights trainer `id` under `choice`, which is off again after it.
local function fightUnder(env, id, choice)
  local undo = env.setup:apply(choice)
  local last = { id = id, choice = choice }
  local ran, ok, why = pcall(env.fight.trainer, env.fight, id, { onOver = function(result)
    undo()
    last.result = result
  end })
  if ran and ok then
    env.last = last
    return true
  end
  undo()
  error(ran and why or ok, 0)
end

-- The Battle page's own rows and team page, which fight and build with this.
local function bossCtx(env)
  return { menu = env.menu, parts = env.parts, world = env.world,
    fight = { trainer = function(_, id) return fightUnder(env, id, env.setup:copy()) end },
    build = function(id)
      return env.setup:during(env.setup:copy(), function() return Team.build(env.parts, id) end)
    end }
end

local function optionRow(env, exports, key)
  local row, setup = exports.Settings.byKey[key], env.setup
  local now, at = setup:value(key), 1
  for i, pair in ipairs(row.values) do if pair[1] == now then at = i end end
  return { label = row.label, value = row.values[at][2], colour = setup.choice[key] and "gold" or nil,
    action = function() setup.choice[key] = row.values[at % #row.values + 1][1] end }
end

local function badgesRow(env)
  local setup = env.setup
  return { label = "Badges", value = setup:value("badges"), colour = setup.choice.badges and "gold" or nil,
    action = function()
      env.menu:push(Number.new({ title = "Badges", label = "Badges", value = setup:value("badges"), min = 0,
        max = Marks.BADGES, onSet = function(count) setup.choice.badges = count end }))
    end }
end

local function openBosses(env, exports)
  local ctx = bossCtx(env)
  local bosses = Rosters.group(Battle.read(env.parts),
    { family = env.world.family(), rival = env.session().rivalName })
  env.menu:push(List.new({ title = "Fight a boss", hint = ChallengePage.BOSS_HINT, onStart = Battle.seeTeam(ctx),
    rows = function()
      local rows = { optionRow(env, exports, "difficulty"), optionRow(env, exports, "trainerDex"), badgesRow(env),
        { label = "As in the save", value = next(env.setup.choice) and "Forget these" or "Yes",
          action = function() env.setup.choice = {} end } }
      for _, group in ipairs(bosses) do rows[#rows + 1] = Battle.groupRow(ctx, group) end
      return rows
    end }))
end

local function bossName(env, id)
  local constants = env.parts.Constants.of(env.parts.Profile.active().id)
  local info = env.parts.Trainers.foeFromId(id)
  return info and Names.title(info.trainerName) or constants.trainers.byId.TRAINER_[id]
end

local RESULTS = { win = "won", lose = "lost", run = "left", draw = "draw" }

local function againRow(env)
  local last = env.last
  if not last then
    return { label = "The same boss again", value = "None yet",
      action = function(list) list:say("Fight one first", "red") end }
  end
  local result = RESULTS[last.result]
  return { label = "The same boss again", value = bossName(env, last.id) .. (result and ", " .. result or ""),
    colour = "green", action = function() fightUnder(env, last.id, last.choice) end }
end

-- --------------------------------------------------------- the level cap

local function capRow(exports, cap)
  local on = exports.option("levelCap") == "on"
  return { label = "Level cap now", value = (cap and "Lv " .. cap or "None") .. (on and "" or ", LEVEL CAP is off") }
end

-- Whoever is under the cap goes up to it; nobody goes down.
local function raiseRow(env, cap)
  local under = {}
  for _, mon in ipairs(env.session().party) do
    if cap and not mon.isEgg and mon.level < cap then under[#under + 1] = mon end
  end
  return { label = "Raise the party to it", value = #under .. " under it", action = function(list)
    if #under == 0 then return list:say(cap and "Nobody is under it" or "There is no cap after the League") end
    env.menu:edit(list, function()
      for _, mon in ipairs(under) do env.mons:setLevel(mon, cap) end
    end, ("%d at level %d"):format(#under, cap))
  end }
end

-- ------------------------------------------------------------- the AI

local function speciesName(env, mon) return Names.title(env.parts.Pokemon.name(mon.species)) end

local function chosen(env, turn)
  if turn.kind == "switch" then return "Sends " .. (turn.next and speciesName(env, turn.next) or "another") end
  if turn.kind == "item" then return "Uses " .. env.catalog:item(turn.item) end
  local id = turn.slot and turn.moves[turn.slot]
  return id and env.catalog:move(id) or Names.title(turn.kind)
end

local function hpRow(env, label, mon)
  return { label = label, value = ("%s, %d%% HP"):format(speciesName(env, mon), mon.percent) }
end

local function turnRows(env, turn)
  local rows = { { label = "It chose", value = chosen(env, turn), colour = "green" } }
  for slot = 1, 4 do
    local id = tonumber(turn.moves[slot]) or 0
    if turn.scores and id ~= 0 then
      rows[#rows + 1] = { label = env.catalog:move(id), value = tostring(turn.scores[slot]),
        colour = turn.kind == "move" and slot == turn.slot and "green" or nil }
    end
  end
  if turn.own then rows[#rows + 1] = hpRow(env, "With", turn.own) end
  if turn.foe then rows[#rows + 1] = hpRow(env, "Against", turn.foe) end
  for _, text in ipairs(turn.rules) do rows[#rows + 1] = { label = text, colour = "gold" } end
  if turn.double then rows[#rows + 1] = { label = "A double battle does not tell its scores" } end
  return rows
end

local function openThoughts(env)
  env.menu:push(List.new({ title = "What the AI thought", hint = "Newest first   A: scores   B: back",
    empty = "No trainer battle since the game started", rows = function()
      local rows, turns = {}, env.log.turns
      for i = #turns, 1, -1 do
        local turn = turns[i]
        local title = ("Turn %d, %s"):format(turn.turn, turn.own and speciesName(env, turn.own) or "?")
        rows[#rows + 1] = { label = title, value = chosen(env, turn), action = function()
          env.menu:push(List.new({ title = title, hint = "B: back", rows = function() return turnRows(env, turn) end }))
        end }
      end
      return rows
    end }))
end

-- With the difficulty and the AI.
local function bossRows(env, exports)
  local turns = #env.log.turns
  return {
    { label = "Fight a boss", value = "Difficulty, badges, Pokedex", action = function() openBosses(env, exports) end },
    againRow(env),
    { label = "What the AI thought", value = turns .. (turns == 1 and " choice" or " choices"),
      action = function() openThoughts(env) end },
  }
end

function ChallengePage.rows(env, exports)
  local rows = exports.Settings.byKey.difficulty and bossRows(env, exports) or {}
  if exports.LevelCap then
    local cap = exports.LevelCap.current(true)
    rows[#rows + 1] = capRow(exports, cap)
    rows[#rows + 1] = raiseRow(env, cap)
  end
  return rows
end

-- What src/ModPage.lua installs.  env: menu, parts, world, catalog, mons,
-- fight, marks, log (an AiLog), exports().
function ChallengePage.new(env)
  env.session = env.parts.Runtime.getSession
  env.setup = Setup.new(env.marks, env.exports)
  return { exports = env.exports, order = ChallengePage.ORDER, label = "Advance Challenge",
    tests = function(exports) return ChallengePage.rows(env, exports) end }
end

return ChallengePage
