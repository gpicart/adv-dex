-- The legendaries on the map (docs/dev/dex-plan.md, "Legendaries"): each one
-- stands on its spot (src/legends/) once it is time, and only a catch takes
-- it away.
--
-- They are the engine's runtime objects, which a save does not hold, so
-- `refresh` puts them there each time a map is entered.
local Legends = {}

Legends.OWNER = "adv_wild:legends"

local PREFIXES = { EM = true, RU = true, SA = true, FR = true, LG = true }
local FACE_DOWN = 8
local CAUGHT = { catch = true, caught = true }  -- the battle's own word is "catch"

-- "EM_ROUTE118" is ROUTE118.
function Legends.mapName(mapId)
  local prefix, rest = tostring(mapId):match("^(%u%u)_(.+)$")
  return PREFIXES[prefix] and rest or mapId
end

local function savedKey(spot) return "legend." .. spot.name end
local function scriptKey(spot) return Legends.OWNER .. ":" .. spot.name end

-- Whether it stands there now.  `state` = { game, wild, badges, league }.
function Legends.present(spot, state)
  if state.wild == "game" or (spot.national and state.wild ~= "national") then return false end
  if spot.only and not spot.only[state.game] then return false end
  if state.league then return true end
  return spot.when == "badges" and state.badges >= 8
end

-- Its cry, then the battle.
function Legends.script(species, level)
  return {
    { op = "lock" },
    { op = "waitse" },
    { op = "playmoncry", species, 2 },
    { op = "delay", 40 },
    { op = "waitmoncry" },
    { op = "setwildbattle", species, level, 0 },
    { op = "dowildbattle" },
    { op = "release" },
    { op = "end" },
  }
end

local function named(spots, name)
  for _, spot in ipairs(spots) do if spot.name == name then return spot end end
end

local function standing(env, mapId, key)
  for _, def in ipairs(env.Objects.runtimeByMap[mapId] or {}) do
    if def.owner == Legends.OWNER and def.scriptKey == key then return def end
  end
end

local function place(env, bundle, mapId, spot)
  local species = env.species(spot.name)
  if not species then return end
  bundle.scripts[scriptKey(spot)] = Legends.script(species, spot.level)
  local picture = env.graphicsId(species)
  env.Objects.addRuntimeObject(mapId, {
    x = spot.x, y = spot.y, graphicsId = picture, graphics = picture,
    movementType = FACE_DOWN, rangeX = 0, rangeY = 0, scriptKey = scriptKey(spot),
  }, Legends.OWNER)
end

-- Every spot of the region, not only the entered map's: the next map over is
-- drawn too.
function Legends.refresh(env, spots)
  local bundle, state = env.bundle(), env.state()
  if not bundle or not bundle.events then return end
  for _, spot in ipairs(spots) do
    local mapId = env.mapId(spot.map)
    if bundle.events[mapId] then
      local there = standing(env, mapId, scriptKey(spot))
      local due = (Legends.present(spot, state) or env.called[spot.name]) and not env.save:get(savedKey(spot))
      if due and not there then place(env, bundle, mapId, spot) end
      if there and not due then env.Objects.removeRuntimeObject(there.id, Legends.OWNER) end
    end
  end
end

-- The spots the running game can have with this WILD value, for the Pokedex.
function Legends.spots(spots, state)
  local all = { game = state.game, wild = state.wild, badges = 8, league = true }
  local out = {}
  for _, spot in ipairs(spots) do
    if Legends.present(spot, all) then out[#out + 1] = spot end
  end
  return out
end

-- For a test (src/Tests.lua): `name` stands on its spot from now on, caught
-- before or not, whatever it waits for, until the game is closed.
function Legends.call(env, spots, name)
  local spot = assert(named(spots, name), "no spot for " .. tostring(name))
  env.called[name] = true
  env.save:set(savedKey(spot), nil)
  return spot
end

-- For a test: as if none had been caught.
function Legends.forget(env, spots)
  for _, spot in ipairs(spots) do env.save:set(savedKey(spot), nil) end
end

-- env = { Objects, save, bundle(), state(), species(name), mapId(name),
--         graphicsId(species), called (names a test has called) }
function Legends.install(env, events, spots)
  local fighting
  local function refresh() Legends.refresh(env, spots) end
  events:on("map.entered", refresh)
  events:on("map.reloaded", refresh)
  events:on("script.started", function(event)
    fighting = nil
    for _, spot in ipairs(spots) do
      if event.key == scriptKey(spot) then fighting = spot end
    end
  end)
  events:on("battle.ended", function(event)
    if not fighting or not CAUGHT[event.result] then return end
    env.save:set(savedKey(fighting), true)
    fighting = nil
    refresh()
  end)
end

return Legends
