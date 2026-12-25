-- The event islands the games already have: after the League someone in the
-- harbour hands over the ferry's tickets, one each time the player talks to
-- them, and an island's Pokemon that fainted or was left is there again on
-- the next visit.
local Tickets = {}

Tickets.OWNER = "adv_wild:tickets"

local FACE_DOWN = 8

local TEXT = {
  give = "I've sailed all my life, and I kept\\nthis for a real CHAMPION.",
  after = "Show the %s at the\\ncounter. The ferry will take you\\lto %s!",
  done = "That's every ticket I had.\\nFair winds, CHAMPION!",
  full = "Your BAG is full.\\nCome back when there's room.",
}

local function key(name) return Tickets.OWNER .. ":" .. name end

local function talk(R, name) return R.append(R.say(key(name)), R.finish()) end

-- One ticket: on to the next one if the player has had it.
local function ticketRows(R, ticket, flag, name, after)
  local rows = R.append(R.ifFlag(flag, after), R.say(key("give")))
  R.append(rows, R.give(ticket.item, key("full")))
  rows[#rows + 1] = { op = "setflag", flag, flag = flag }
  return R.append(rows, talk(R, name))
end

-- The scripts and texts by key; talking starts at key("start").
-- `R`: ScriptRows; `afterText`: what follows a ticket, when it is not Hoenn's.
function Tickets.build(R, tickets, flagId, afterText)
  local scripts, texts = {}, {}
  for _, name in ipairs({ "give", "done", "full" }) do texts[key(name)] = TEXT[name] end
  scripts[key("done")], scripts[key("full")] = talk(R, "done"), talk(R, "full")
  local after = key("done")
  for i = #tickets, 1, -1 do
    local ticket, name = tickets[i], "ticket" .. i
    texts[key(name)] = (afterText or TEXT.after):format(ticket.name, ticket.place)
    scripts[key(name)] = ticketRows(R, ticket, flagId(ticket.flag), name, after)
    after = key(name)
  end
  scripts[key("start")] = R.append({ { op = "lock" }, { op = "faceplayer" } }, R.jump(after))
  return scripts, texts
end

local function ticketsFor(list, wild)
  local out = {}
  for _, ticket in ipairs(list) do
    if not ticket.national or wild == "national" then out[#out + 1] = ticket end
  end
  return out
end

local function giver(env, mapId)
  for _, def in ipairs(env.Objects.runtimeByMap[mapId] or {}) do
    if def.owner == Tickets.OWNER then return def end
  end
end

local function installScripts(env, bundle, list, afterText)
  local scripts, texts = Tickets.build(env.ScriptRows, list, env.flagId, afterText)
  for name, rows in pairs(scripts) do bundle.scripts[name] = rows end
  for name, text in pairs(texts) do bundle.text[name] = env.toText(text) end
end

local function refreshGiver(env, region, state)
  local bundle, spot = env.bundle(), region.TICKET_GIVER
  local mapId = env.mapId(spot.map)
  if not bundle or not bundle.events or not bundle.events[mapId] then return end
  local there = giver(env, mapId)
  if state.wild == "game" or not state.league then
    if there then env.Objects.removeRuntimeObject(there.id, Tickets.OWNER) end
    return
  end
  installScripts(env, bundle, ticketsFor(region.TICKETS[state.game] or {}, state.wild), region.AFTER)
  if there then return end
  env.Objects.addRuntimeObject(mapId, {
    x = spot.x, y = spot.y, graphicsId = spot.graphicsId, graphics = spot.graphicsId,
    movementType = FACE_DOWN, rangeX = 0, rangeY = 0, scriptKey = key("start"),
  }, Tickets.OWNER)
end

-- The islands forget the ones that were not caught.
local function bringBack(env, region, state)
  if state.wild == "game" then return end
  for _, row in ipairs(region.GONE[state.game] or {}) do
    local flag = env.flagId(row.flag)
    if env.getFlag(flag) and not (row.species and env.caught(row.species)) then env.clearFlag(flag) end
  end
end

function Tickets.refresh(env, region)
  local state = env.state()
  refreshGiver(env, region, state)
  bringBack(env, region, state)
end

-- env = Legends' and { ScriptRows, toText(ascii), flagId(name), getFlag(id),
--         clearFlag(id), caught(speciesName) }
function Tickets.install(env, events, region)
  local function refresh() Tickets.refresh(env, region) end
  events:on("map.entered", refresh)
  events:on("map.reloaded", refresh)
end

return Tickets
