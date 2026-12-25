-- Battle: the Bosses, Trainers and Wild tabs.  A fights, START shows the
-- team without fighting; someone with several battles opens them first.
--
-- Who is there: src/Rosters.lua.  The fight: src/Fight.lua.
local MODULE = ...
local function own(name) return require(MODULE:gsub("Battle$", name)) end
local List, Rosters, TeamPage, Wild = own("List"), own("Rosters"), own("TeamPage"), own("Wild")

local Battle = {}

Battle.ORDER = 50
Battle.TABS = { "Bosses", "Trainers", "Wild" }
Battle.HINT = "A: fight   START: see the team   B: back"
Battle.TABS_HINT = "A: fight   START: team   %s: tab   B: back"

-- The engine's trainers as src/Rosters.lua reads them.
function Battle.read(parts)
  local constants = parts.Constants.of(parts.Profile.active().id)
  local names, classes = constants.trainers.byId.TRAINER_, constants.trainer_classes.byId.TRAINER_CLASS_
  local out = {}
  for id, row in pairs(parts.Trainers.pack().trainers) do
    local top, class = 0, tonumber(row.class)
    for _, mon in ipairs(row.party or {}) do top = math.max(top, tonumber(mon.level) or 0) end
    out[#out + 1] = { id = id, const = names[id] or "TRAINER_" .. id, classConst = classes[class] or tostring(class),
      className = row.className, name = row.name, count = #(row.party or {}), top = top,
      double = row.doubleBattle and true or false }
  end
  table.sort(out, function(a, b) return a.id < b.id end)
  return out
end

-- "May: Route 110 Mudkip"; "Roxanne 2" says it all.
local function title(group, battle)
  if not group.kind or battle.label:find(group.label, 1, true) then return battle.label end
  return group.label .. ": " .. battle.label
end

local openBattles

-- START: the row's team, or its battles when it has several.
function Battle.seeTeam(ctx)
  return function(_, row)
    if row.battle then TeamPage.open(ctx, row.title or row.label, row.battle.id) end
    if row.group then openBattles(ctx, row.group) end
  end
end

function openBattles(ctx, group)
  ctx.menu:push(List.new({ title = group.label, hint = Battle.HINT, onStart = Battle.seeTeam(ctx), rows = function()
    local rows = {}
    for i, battle in ipairs(group.battles) do
      rows[i] = { label = battle.label, value = Rosters.size(battle) .. (battle.double and ", double" or ""),
        battle = battle, title = title(group, battle),
        action = function() ctx.fight:trainer(battle.id) end }
    end
    return rows
  end }))
end

-- A person's or a class's row.  Another page passes its own `fight` and
-- `build` (src/TeamPage.lua) in `ctx`.
function Battle.groupRow(ctx, group)
  local one = #group.battles == 1 and group.battles[1]
  local size = one and Rosters.size(one) or #group.battles .. " battles"
  return { label = one and not group.kind and group.label .. " " .. one.label or group.label,
    battle = one or nil, group = not one and group or nil,
    value = group.kind and group.kind .. ", " .. size or size,
    action = function() if one then ctx.fight:trainer(one.id) else openBattles(ctx, group) end end }
end

local function afterRow(fight)
  return { label = "After the battle", value = fight.keep and "Keeps what changed" or "All as before",
    action = function() fight.keep = not fight.keep end }
end

local function open(ctx, state)
  local bosses, trainers = Rosters.group(Battle.read(ctx.parts),
    { family = ctx.world.family(), rival = ctx.parts.Runtime.getSession().rivalName })
  local groups = { bosses, trainers }
  ctx.menu:push(List.new({
    title = "Battle", tabs = Battle.TABS, tab = state.tab, hint = Battle.TABS_HINT:format(ctx.world.tabKey()),
    onTab = function(tab) state.tab = tab end, onStart = Battle.seeTeam(ctx),
    rows = function(list)
      local rows = groups[list.tab] and {} or Wild.rows(ctx, state.wild)
      for i, group in ipairs(groups[list.tab] or {}) do rows[i] = Battle.groupRow(ctx, group) end
      table.insert(rows, 1, afterRow(ctx.fight))
      return rows
    end,
  }))
end

-- ctx = { menu, parts, catalog, world, fight }
function Battle.install(ctx)
  local state = { tab = 1, wild = Wild.new() }
  ctx.menu:add({ order = Battle.ORDER, label = "Battle", value = function() return "Bosses, trainers, wild" end,
    action = function() open(ctx, state) end })
end

return Battle
