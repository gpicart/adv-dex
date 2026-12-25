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

-- Two joined regions have a giver each, so the keys say whose they are.
local function keysOf(region)
  return function(name) return ("%s:%s:%s"):format(Tickets.OWNER, region, name) end
end

local function talk(R, id) return R.append(R.say(id), R.finish()) end

-- One ticket: on to the next one if the player has had it.
local function ticketRows(R, key, ticket, flag, name, after)
  local rows = R.append(R.ifFlag(flag, after), R.say(key("give")))
  R.append(rows, R.give(ticket.item, key("full")))
  rows[#rows + 1] = { op = "setflag", flag, flag = flag }
  return R.append(rows, talk(R, key(name)))
end

-- The scripts and texts by key, and the key where talking starts.
-- `R`: ScriptRows; `region`: src/legends/'s, for its ID and its AFTER, what
-- follows a ticket when it is not Hoenn's.
function Tickets.build(R, region, tickets, flagId)
  local scripts, texts, key = {}, {}, keysOf(region.ID)
  for _, name in ipairs({ "give", "done", "full" }) do texts[key(name)] = TEXT[name] end
  scripts[key("done")], scripts[key("full")] = talk(R, key("done")), talk(R, key("full"))
  local after = key("done")
  for i = #tickets, 1, -1 do
    local ticket, name = tickets[i], "ticket" .. i
    texts[key(name)] = (region.AFTER or TEXT.after):format(ticket.name, ticket.place)
    scripts[key(name)] = ticketRows(R, key, ticket, flagId(ticket.flag), name, after)
    after = key(name)
  end
  scripts[key("start")] = R.append({ { op = "lock" }, { op = "faceplayer" } }, R.jump(after))
  return scripts, texts, key("start")
end

-- In a game with two regions each keeps the tickets for its own.
local function leftOut(env, ticket)
  return (ticket.species and env.across(ticket.species)) or (ticket.alone and env.joined()) or false
end

local function ticketsFor(env, region, state)
  local out = {}
  for _, ticket in ipairs(region.TICKETS[state.game] or {}) do
    if (not ticket.national or state.wild == "national") and not leftOut(env, ticket) then out[#out + 1] = ticket end
  end
  return out
end

local function giver(env, mapId)
  for _, def in ipairs(env.Objects.runtimeByMap[mapId] or {}) do
    if def.owner == Tickets.OWNER then return def end
  end
end

-- Answers where talking starts.
local function installScripts(env, bundle, region, list)
  local scripts, texts, start = Tickets.build(env.ScriptRows, region, list, env.flagId)
  for name, rows in pairs(scripts) do bundle.scripts[name] = rows end
  for name, text in pairs(texts) do bundle.text[name] = env.toText(text) end
  return start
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
  local start = installScripts(env, bundle, region, ticketsFor(env, region, state))
  if there then return end
  local picture = env.sprite(spot.graphicsId)
  env.Objects.addRuntimeObject(mapId, {
    x = spot.x, y = spot.y, graphicsId = picture, graphics = picture, region = env.region,
    movementType = FACE_DOWN, rangeX = 0, rangeY = 0, scriptKey = start,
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
  if not state then return end
  refreshGiver(env, region, state)
  bringBack(env, region, state)
end

-- env = Legends' and { ScriptRows, toText(ascii), flagId(name), getFlag(id),
--         clearFlag(id), caught(speciesName), sprite(id), region,
--         across(speciesName), joined() } (shared/Story.lua)
function Tickets.install(env, events, region)
  local function refresh() Tickets.refresh(env, region) end
  events:on("map.entered", refresh)
  events:on("map.reloaded", refresh)
end

return Tickets
