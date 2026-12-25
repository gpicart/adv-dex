-- Advance Moves' page, with what the installed parts of the pack have
-- (src/MovesMods.lua): its moves, TMs, items and tutors at hand, their
-- animations, and foes that show a move's category.
local MODULE = ...
local List = require(MODULE:gsub("MovesPage$", "List"))
local Names = require(MODULE:gsub("MovesPage$", "Names"))
local Dummies = require(MODULE:gsub("MovesPage$", "Dummies"))
local ModOptions = require(MODULE:gsub("MovesPage$", "ModOptions"))
local MovesMods = require(MODULE:gsub("MovesPage$", "MovesMods"))

local MovesPage = {}

MovesPage.ORDER = 70
-- The options the mods read only when the game starts.
MovesPage.AT_START = { fairy = true, movedata = true, movesets = true, newmoves = true, itemshops = true,
  bagspace = true }
-- How many times a move's animation plays in a row, a hit or a turn each:
-- the new ones by effect, the game's by number (Razor Wind, Fly, Solar Beam,
-- Dig, Skull Bash, Sky Attack, Dive, Bounce).
MovesPage.TIMES = { TRIPLE_KICK = 3, DOUBLE_HIT = 2, SEMI_INVULNERABLE = 2 }
MovesPage.TWO_TURNS = { [13] = 2, [19] = 2, [76] = 2, [91] = 2, [130] = 2, [143] = 2, [291] = 2, [340] = 2 }
local MOVES = 4

-- ------------------------------------------------------------ the moves

-- The catalog's rows of the moves the mod adds.
local function newMoves(env, exports)
  local rows = {}
  for _, row in ipairs(env.catalog:allMoves()) do
    if exports.NewMoves.byNumber[row.id] then rows[#rows + 1] = row end
  end
  return rows
end

local function teach(env, list, mon, slot, id)
  return env.menu:choose(list, function() return env.mons:setMove(mon, slot, id) end,
    ("%s knows %s"):format(env.nameOf(mon), env.catalog:move(id)))
end

local function openForget(env, mon, id)
  env.menu:push(List.new({ title = "Forget which one?", hint = "A: pick   B: back", rows = function()
    local rows = {}
    for slot, known in ipairs(mon.moves) do
      rows[slot] = { label = env.catalog:move(known), action = function(list)
        teach(env, list, mon, slot, id)
      end }
    end
    return rows
  end }))
end

local function canLearn(env, species, id)
  for _, row in ipairs(env.catalog:learnedMoves(species)) do if row.id == id then return true end end
  return false
end

-- Who of the party gets move `id`: anyone, able to learn it or not.
local function openPupils(env, id)
  local Pokemon, able = env.parts.Pokemon, {}
  for _, mon in ipairs(env.session().party) do able[mon.species] = canLearn(env, mon.species, id) end
  env.menu:push(List.new({ title = env.catalog:move(id), hint = "A: teach   B: back", rows = function()
    local rows = {}
    for i, mon in ipairs(env.session().party) do
      local knows = Pokemon.knowsMove(mon, id)
      rows[i] = { label = env.nameOf(mon), colour = knows and "green" or nil,
        value = knows and "Knows it" or able[mon.species] and "Learns it" or "Does not learn it",
        action = function(list)
        if #mon.moves >= MOVES and not knows then return openForget(env, mon, id) end
        env.menu:edit(list, function() return env.mons:setMove(mon, #mon.moves + 1, id) end, "Taught")
      end }
    end
    return rows
  end }))
end

local function openTeach(env, exports)
  env.menu:push(List.new({ title = "Teach a new move", hint = "A: to whom   LEFT/RIGHT: page   B: back",
    rows = function()
      local rows = newMoves(env, exports)
      for _, row in ipairs(rows) do row.action = function() openPupils(env, row.id) end end
      return rows
    end }))
end

-- ----------------------------------------------------- the TMs and items

-- A row that gives one of each of `ids` the bag has not.
local function giveRow(env, label, ids)
  local Bag, bag = env.parts.Bag, env.session().bag
  local have = 0
  for _, id in ipairs(ids) do if Bag.has(bag, id) then have = have + 1 end end
  local value = ("%d of %d"):format(have, #ids)
  return { label = label, value = value, colour = have == #ids and "green" or nil, action = function(list)
    env.menu:edit(list, function()
      for _, id in ipairs(ids) do
        if not Bag.has(bag, id) and not Bag.add(bag, id, 1) then return false, "the pocket is full" end
      end
      return true
    end, "All in the bag")
  end }
end

local function keysOf(set)
  local ids = {}
  for id in pairs(set) do ids[#ids + 1] = id end
  table.sort(ids)
  return ids
end

-- ------------------------------------------------------------ the tutors

-- { { map, x, y, facing, badges, moves } } in the mod's order: the cell in
-- front of each.  A Pokemon Center has a table below its tutor.
function MovesPage.tutors(Tutors, maps)
  local list = {}
  for id in pairs(maps) do
    local place = Tutors.at(id)
    if place then
      local row, below = Tutors.ROWS[place[1]], not id:find("POKEMON_CENTER") or place[1] == #Tutors.ROWS
      list[#list + 1] = { order = place[1], map = id, badges = row.badges, moves = row.moves,
        x = place[2] - (below and 0 or 1), y = place[3] + (below and 1 or 0), facing = below and "up" or "right" }
    end
  end
  table.sort(list, function(a, b) return a.order < b.order end)
  return list
end

-- `count` badges, of the region the map `id` is in.
local function giveBadges(env, count, id)
  local region = env.world.regions.added(id)
  if region then
    for i = 1, count do region.setBadge(i, true) end
    return
  end
  local store = env.parts.Space.getStore()
  for i = 1, count do env.parts.Flags.setBadge(store, i, true) end
end

local function goToTutor(env, spot)
  env.touch()
  giveBadges(env, spot.badges, spot.map)
  env.menu:leave()
  env.world.warp(spot.map, spot.x, spot.y, spot.facing)
end

local function openTutors(env, exports)
  env.menu:push(List.new({ title = "Go to a tutor", hint = "A: go, with the badges it asks for   B: back",
    rows = function()
      local rows, maps = {}, env.world.maps()
      for i, spot in ipairs(MovesPage.tutors(exports.Tutors, maps)) do
        rows[i] = { label = Names.title(env.world.nameOf(spot.map, maps[spot.map].regionMapSectionId)),
          value = ("%d moves, %d badges"):format(#spot.moves, spot.badges),
          action = function() goToTutor(env, spot) end }
      end
      return rows
    end }))
end

-- ------------------------------------------------------- Mr. EV's family

-- Just inside a Pokemon Center's door, where the family sees you come in.
MovesPage.DOOR = { 7, 8 }

-- As if nobody had met them, and with the badges they ask for of the place's
-- region: their scene plays again.  A warp to the map the player is on is no
-- arrival, and nobody would come: there it is for the next time in.
local function goToFamily(env, training, map, list)
  local function prepare()
    giveBadges(env, training.Family.BADGES, map)
    training.forget()
    return true
  end
  if env.parts.Map.current == map then
    return env.menu:edit(list, prepare, "Go out and come in again")
  end
  env.touch()
  prepare()
  env.menu:leave()
  env.world.warp(map, MovesPage.DOOR[1], MovesPage.DOOR[2], "up")
end

-- A row for each region: the family has one place in each.
local function familyRows(env, training)
  local rows, maps = {}, env.world.maps()
  for _, region in ipairs(env.world.regions.list()) do
    for id, map in pairs(maps) do
      if training.Family.wallAt(id) and region.owns(id) then
        rows[#rows + 1] = { label = Names.title(env.world.nameOf(id, map.regionMapSectionId)),
          value = ("%d badges"):format(training.Family.BADGES),
          action = function(list) goToFamily(env, training, id, list) end }
      end
    end
  end
  return rows
end

local function openFamily(env, training)
  env.menu:push(List.new({ title = "Meet Mr. EV's family", hint = "A: go, as if for the first time   B: back",
    rows = function() return familyRows(env, training) end }))
end

-- ----------------------------------------------------------- the battles

local function leadLevel(env)
  for _, mon in ipairs(env.session().party) do
    if not mon.isEgg and (tonumber(mon.hp) or 0) > 0 then return mon.level end
  end
  return 1
end

local function shown(env, exports, id)
  local new = exports.NewMoves and exports.NewMoves.byNumber[id]
  return { id = id, name = env.parts.Pokemon.moveName(id),
    times = new and MovesPage.TIMES[new.effect] or MovesPage.TWO_TURNS[id],
    power = env.parts.Pokemon.battleMove(id).power }
end

local function show(env, exports, rows)
  local moves = {}
  for i, row in ipairs(rows) do moves[i] = shown(env, exports, row.id) end
  env.show:play(moves)
  local ran, ok = pcall(env.fight.start, env.fight, Dummies.make("defense", leadLevel(env)),
    { wild = true, onOver = function() env.show:stop() end })
  if ran and ok then return end
  env.show:stop()
  error(ran and "the battle did not start" or ok, 0)
end

local function openShow(env, exports)
  local cache, tabs = {}, exports.NewMoves and { "New moves", "Every move" } or { "Every move" }
  env.menu:push(List.new({
    title = "See animations", tabs = tabs,
    hint = "A: see it, B ends it   " .. env.world.tabKey() .. ": tab", rows = function(list)
      if cache[list.tab] then return cache[list.tab] end
      local new = tabs[list.tab] == "New moves"
      local moves = new and newMoves(env, exports) or env.catalog:allMoves()
      local rows = new and { { label = "All of them in a row", colour = "green", value = #moves,
        action = function() show(env, exports, moves) end } } or {}
      for _, row in ipairs(moves) do
        rows[#rows + 1] = { label = row.label, value = row.value,
          action = function() show(env, exports, { row }) end }
      end
      cache[list.tab] = rows
      return rows
    end }))
end

local function fightRow(env, label, value, foe, opts)
  return { label = label, value = value, colour = "green",
    action = function() env.fight:start(foe(leadLevel(env)), opts) end }
end

-- What Advance Movesets, Advance Items and Advance Learning bring, those that are there.
local function givenRows(env, exports)
  local rows = {}
  local function add(there, row) if there then rows[#rows + 1] = row() end end
  add(exports.NewMoves, function()
    return { label = "Teach a new move", action = function() openTeach(env, exports) end }
  end)
  add(exports.machines, function() return giveRow(env, "Every new TM", keysOf(exports.machines)) end)
  add(exports.Items, function() return giveRow(env, "Every new item", keysOf(exports.Items.BY_NUMBER)) end)
  add(exports.Tutors, function()
    return { label = "Go to a tutor", action = function() openTutors(env, exports) end }
  end)
  add(exports.training, function()
    return { label = "Meet Mr. EV's family", action = function() openFamily(env, exports.training) end }
  end)
  return rows
end

function MovesPage.rows(env, exports)
  local rows = givenRows(env, exports)
  for _, row in ipairs({
    { label = "See animations", action = function() openShow(env, exports) end },
    fightRow(env, "Foe of high Defense", "Special hurts it",
      function(level) return Dummies.make("defense", level) end, { wild = true }),
    fightRow(env, "Foe of high Sp. Def", "Physical hurts it",
      function(level) return Dummies.make("special", level) end, { wild = true }),
    fightRow(env, "Double battle", "One of each",
      function(level) return Dummies.pair(level, env.parts.Trainers.foeFromId(1)) end, { double = true }),
  }) do rows[#rows + 1] = row end
  return rows
end

-- What src/ModPage.lua installs.  env: menu, parts, world, catalog, mons,
-- fight, show (an AnimShow), nameOf(mon).
function MovesPage.new(env)
  env.session = env.parts.Runtime.getSession
  env.touch = env.menu.env.touch
  local options
  return {
    order = MovesPage.ORDER, label = "Advance Moves", exports = MovesMods.exports,
    settings = function()
      options = options or ModOptions.new(env.parts, MovesMods.IDS, MovesPage.AT_START)
      return options
    end,
    tests = function(exports) return MovesPage.rows(env, exports) end,
  }
end

return MovesPage
