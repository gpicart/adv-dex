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
  for _, area in ipairs(m["shared.Areas"]) do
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

-- The line sets WILD plays with: the region's guests, what only some of its
-- games get, the choices, and on NATIONAL the other regions' species.
local function lineSets(m, gameId, national)
  local name = (gameId == "firered" or gameId == "leafgreen") and "Kanto" or "Hoenn"
  local region, wide = m["guests." .. name], national and m["national." .. name] or {}
  local extra = region.EXTRA and region.EXTRA.only[gameId] and region.EXTRA.MAPS
  return {
    { kind = "guests", maps = region.MAPS },
    { kind = "guests", maps = extra or {} },
    { kind = "guests", maps = wide.MAPS or {} },
    { kind = "choices", maps = region.CHOICES },
    { kind = "choices", maps = wide.CHOICES or {} },
  }
end

-- Every map's lines, by name; two sets on one area are one longer line.
local function linesByMap(sets)
  local out = {}
  for _, set in ipairs(sets) do
    for name, lines in pairs(set.maps) do
      out[name] = out[name] or { guests = {}, choices = {} }
      local mine = out[name][set.kind]
      for key, line in pairs(lines) do mine[key] = mine[key] and mine[key] .. ", " .. line or line end
    end
  end
  return out
end

local function buildMaps(m, engine, national)
  local tables, maps = engine.Encounters._tables, {}
  for name, lines in pairs(linesByMap(lineSets(m, engine.Profile.active().id, national))) do
    local header = findMap(tables, name)
    local fields = header and buildMap(m, engine, header, lines)
    if fields then maps[idOf(header)] = complete(fields) end
  end
  return maps
end

-- The guests of the running game, by map number ("group:num").  Built once
-- per game and WILD value.
local function newAtlas(m, engine, mode)
  local atlas, builtFor, built = {}, nil, nil
  function atlas.maps()
    engine.Encounters.ensureLoaded()
    if builtFor ~= engine.Encounters._tables then builtFor, built = engine.Encounters._tables, {} end
    local national = mode() == "national"
    built[national] = built[national] or buildMaps(m, engine, national)
    return built[national]
  end
  function atlas.of(header) return header and header.mapGroup and atlas.maps()[idOf(header)] end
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

-- `force.guests`: every encounter is with the guests' table (src/Tests.lua).
-- `hours` (src/HourTables.lua) then gives the slots their hour.
local function wrapRolls(engine, atlas, mode, force, hours)
  local Encounters = engine.Encounters
  for _, name in ipairs(ROLLS) do
    local roll = Encounters[name]
    Encounters[name] = function(mapId, ...)
      local header = Encounters.tableFor(mapId)
      local guests = mode() ~= "game" and atlas.of(header) or nil
      local fields = guests and (force.guests or engine.Rng.Random() % Wild.GUEST_ODDS == 0) and guests or nil
      if hours then fields = hours.fields(mapId, header, guests, fields) end
      if fields then return withGuests(header, fields, roll, mapId, ...) end
      return roll(mapId, ...)
    end
  end
end

local function holds(slots, species, level)
  for _, slot in pairs(slots) do
    if slot.species == species and level >= slot.minLevel and level <= slot.maxLevel then return true end
  end
  return false
end

-- Whether the encounter is one of the map's guests, not one of its own.
function Wild.isGuest(header, fields, species, level)
  local guest = false
  for field, slots in pairs(fields) do
    if holds(header[field].slots, species, level) then return false end
    guest = guest or holds(slots, species, level)
  end
  return guest
end

-- A guest's battle starts with the guests in the map's table too, because
-- adv_challenge's WILD SCALING, called inside, looks there for the levels of
-- the place.
local function wrapBattle(engine, atlas, mode)
  local Bridge = engine.Bridge
  local startWild = Bridge.startWild
  function Bridge.startWild(mod, game, encounter, ...)
    if mode() == "game" or type(encounter) ~= "table" then return startWild(mod, game, encounter, ...) end
    local header = engine.Encounters.tableFor(engine.Map.current)
    local fields = header and atlas.of(header)
    local species, level = encounter.species or encounter.id, tonumber(encounter.level)
    if fields and species and level and Wild.isGuest(header, fields, species, level) then
      return withGuests(header, fields, startWild, mod, game, encounter, ...)
    end
    return startWild(mod, game, encounter, ...)
  end
end

-- `mod`'s modules `m` (Guests, shared.Areas and the guests' tables), the engine's Bridge,
-- Encounters, Map, Pokemon, Profile and Rng, `mode()`, WILD's value, and
-- `force`, what a test asks for, and `hours`, TIME OF DAY's slots (both
-- optional).  Answers the atlas, for the Pokedex.
function Wild.install(m, engine, mode, force, hours)
  local atlas = newAtlas(m, engine, mode)
  wrapRolls(engine, atlas, mode, force or {}, hours)
  wrapBattle(engine, atlas, mode)
  return atlas
end

return Wild
