-- WILD (docs/dev/dex-plan.md, "Wild Pokemon"): on 1 encounter in 4 the map's
-- guests (src/guests/) stand in the game's table while the game rolls.  The
-- slots' odds, Repel, the abilities that change encounters and the encounter
-- rate stay the game's.
--
-- Roaming Pokemon, outbreaks and Feebas's tiles do not come from that table,
-- so they are left alone; so are the maps without guests.
local Wild = {}

-- One encounter in this many is a guest.
Wild.GUEST_ODDS = 4

local ROLLS = { "onStep", "rollSweetScent", "rollRocks", "rollFishing" }
local PREFIXES = { "", "EM_", "RU_", "SA_", "FR_", "LG_" }

local function idOf(header) return header.mapGroup .. ":" .. header.mapNum end

local function findMap(tables, name)
  for _, prefix in ipairs(PREFIXES) do
    if tables[prefix .. name] then return tables[prefix .. name] end
  end
end

-- `rows` with their species' numbers, without those in `known`.
local function resolve(rows, Pokemon, known)
  local out = {}
  for _, row in ipairs(rows) do
    row.species = Pokemon.speciesFromName(row.name)
    if row.species and not known[row.species] then out[#out + 1] = row end
  end
  return out
end

local function nativeSpecies(slots, area)
  local known = {}
  for i = area.from, area.from + #area.odds - 1 do
    local slot = slots[i]
    if slot then known[slot.species] = true end
  end
  return known
end

-- One map's guest slots by field ("land", "fishing" ...), complete lists: the
-- game's slot where no guest took it.  `lines` = { guests, choices }.
local function buildMap(m, engine, header, lines)
  local out
  for _, area in ipairs(m.Guests.AREAS) do
    local native = header[area.field] and header[area.field].slots
    if native then
      local known = nativeSpecies(native, area)
      local slots = m.Guests.slots(area,
        resolve(m.Guests.parse(lines.guests[area.key]), engine.Pokemon, known),
        resolve(m.Guests.parse(lines.choices[area.key]), engine.Pokemon, known))
      if slots then
        out = out or {}
        out[area.field] = out[area.field] or setmetatable({}, { __index = native, native = native })
        for i, slot in pairs(slots) do out[area.field][area.from + i - 1] = slot end
      end
    end
  end
  return out
end

-- The engine walks these lists with # and ipairs: fill in the game's slots.
local function complete(fields)
  for name, slots in pairs(fields) do
    local list = {}
    for i = 1, #getmetatable(slots).native do list[i] = slots[i] end
    fields[name] = list
  end
  return fields
end

-- Every map's lines, by name: the region's guests, what only some of its
-- games get, and the choices.
local function linesByMap(region, gameId)
  local out = {}
  local function add(maps, kind)
    for name, lines in pairs(maps or {}) do
      out[name] = out[name] or { guests = {}, choices = {} }
      for key, line in pairs(lines) do out[name][kind][key] = line end
    end
  end
  add(region.MAPS, "guests")
  if region.EXTRA and region.EXTRA.only[gameId] then add(region.EXTRA.MAPS, "guests") end
  add(region.CHOICES, "choices")
  return out
end

-- The guests of the running game, by map number ("group:num").  Built once
-- per game.
local function newAtlas(m, engine)
  local atlas, builtFor, maps = {}, nil, nil
  local function build()
    local id = engine.Profile.active().id
    local region = (id == "firered" or id == "leafgreen") and m["guests.Kanto"] or m["guests.Hoenn"]
    engine.Encounters.ensureLoaded()
    local tables = engine.Encounters._tables
    if builtFor == tables then return maps end
    builtFor, maps = tables, {}
    for name, lines in pairs(linesByMap(region, id)) do
      local header = findMap(tables, name)
      local fields = header and buildMap(m, engine, header, lines)
      if fields then maps[idOf(header)] = complete(fields) end
    end
    return maps
  end
  function atlas.maps() return build() end
  function atlas.of(header) return header and header.mapGroup and build()[idOf(header)] end
  return atlas
end

-- Runs `roll` with the guests in the map's table, and puts the game's back.
local function withGuests(header, fields, roll, ...)
  local own = {}
  for field, slots in pairs(fields) do own[field], header[field].slots = header[field].slots, slots end
  local result = { pcall(roll, ...) }
  for field, slots in pairs(own) do header[field].slots = slots end
  if not result[1] then error(result[2], 0) end
  return unpack(result, 2, table.maxn(result))
end

local function wrapRolls(engine, atlas, enabled)
  local Encounters = engine.Encounters
  for _, name in ipairs(ROLLS) do
    local roll = Encounters[name]
    Encounters[name] = function(mapId, ...)
      if enabled() and engine.Rng.Random() % Wild.GUEST_ODDS == 0 then
        local header = Encounters.tableFor(mapId)
        local fields = atlas.of(header)
        if fields then return withGuests(header, fields, roll, mapId, ...) end
      end
      return roll(mapId, ...)
    end
  end
end

-- `mod`'s modules `m` (Guests and the guests' tables) and the engine's
-- Encounters, Pokemon, Profile and Rng.  Answers the atlas, for the Pokedex.
function Wild.install(m, engine, enabled)
  local atlas = newAtlas(m, engine)
  wrapRolls(engine, atlas, enabled)
  return atlas
end

return Wild
