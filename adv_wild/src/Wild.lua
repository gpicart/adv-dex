-- WILD (docs/dev/dex-plan.md, "Wild Pokemon"): on 1 encounter in 4 the map's
-- guests (src/guests/) stand in the game's table while the game rolls.  The
-- slots' odds, Repel, the abilities that change encounters and the encounter
-- rate stay the game's.
--
-- Roaming Pokemon, outbreaks and Feebas's tiles do not come from that table,
-- so they are left alone; so are the maps without guests.
--
-- With Kanto and Hoenn joined in one game (shared/Regions.lua) each region's
-- maps have its own guests, but for NATIONAL's that live in the other: the
-- player can go there for them.
local Wild = {}

-- One encounter in this many is a guest.
Wild.GUEST_ODDS = 4

local ROLLS = { "onStep", "rollSweetScent", "rollRocks", "rollFishing" }
local PREFIXES = { "", "EM_", "RU_", "SA_", "FR_", "LG_", "SEVII_" }

local function numberOf(header) return header.mapGroup .. ":" .. header.mapNum end

-- The table of one of the region's maps.
local function findMap(tables, region, name)
  for _, prefix in ipairs(PREFIXES) do
    local id = prefix .. name
    if tables[id] and region.owns(id) then return tables[id] end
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
-- game's slot where no guest took it.  `lines` = { guests, choices }, rows of
-- Guests.parse by area.
local function buildMap(m, engine, header, lines)
  local out
  for _, area in ipairs(m["shared.Areas"]) do
    local native = header[area.field] and header[area.field].slots
    if native then
      local known = nativeSpecies(native, area)
      local slots = m.Guests.slots(area,
        resolve(lines.guests[area.key] or {}, engine.Pokemon, known),
        resolve(lines.choices[area.key] or {}, engine.Pokemon, known))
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

local LINES = { hoenn = "Hoenn", kanto = "Kanto" }

-- The line sets WILD plays with in a region: its guests, what only some of
-- its games get, the choices, and on NATIONAL the other regions' species.
local function lineSets(m, region, national)
  local name = LINES[region.id]
  local own, wide = m["guests." .. name], national and m["national." .. name] or {}
  local extra = own.EXTRA and own.EXTRA.only[region.game] and own.EXTRA.MAPS
  return {
    { kind = "guests", maps = own.MAPS },
    { kind = "guests", maps = extra or {} },
    { kind = "guests", maps = wide.MAPS or {}, wide = true },
    { kind = "choices", maps = own.CHOICES },
    { kind = "choices", maps = wide.CHOICES or {}, wide = true },
  }
end

-- Adds a line's rows to `list`; the ones `across` says live in the other
-- region are marked.
local function addRows(Guests, list, line, across)
  for _, row in ipairs(Guests.parse(line)) do
    row.away = across ~= nil and across(row.name)
    list[#list + 1] = row
  end
  return list
end

-- Every map's rows, by name; two sets on one area are one longer line.
local function rowsByMap(m, sets, across)
  local out = {}
  for _, set in ipairs(sets) do
    for name, lines in pairs(set.maps) do
      out[name] = out[name] or { guests = {}, choices = {} }
      local mine = out[name][set.kind]
      for key, line in pairs(lines) do
        mine[key] = addRows(m.Guests, mine[key] or {}, line, set.wide and across or nil)
      end
    end
  end
  return out
end

-- Fills `maps` with a region's.  `keyOf(header)` is atlas.keyOf.
local function buildRegion(m, engine, region, national, keyOf, maps)
  local function across(name) return engine.regions.across(region.id, name) end
  for name, lines in pairs(rowsByMap(m, lineSets(m, region, national), across)) do
    local header = findMap(engine.Encounters._tables, region, name)
    local fields = header and buildMap(m, engine, header, lines)
    if fields then maps[keyOf(header)] = complete(fields) end
  end
end

-- What a table's number needs in front: two joined games number their maps
-- alike, so those of a region added to the running game carry its name.
local function addedRegions(engine)
  local out, running = {}, engine.Profile.active().id
  for _, region in ipairs(engine.regions.list()) do
    if region.game ~= running then
      for id, header in pairs(engine.Encounters._tables) do
        if region.owns(id) then
          out[header] = region.id .. ":"
          for _, variant in ipairs(header.variants or {}) do out[variant] = out[header] end
        end
      end
    end
  end
  return out
end

-- Whether `species` is on the map because of its guests.
local function addsSpecies(header, fields, species)
  for field, slots in pairs(fields) do
    for i, slot in ipairs(slots) do
      if slot.species == species and header[field].slots[i].species ~= species then return true end
    end
  end
  return false
end

-- The guests of the running game, by map number ("group:num", "kanto:group:num"
-- for the maps of a region another mod adds).  Built once per game and WILD
-- value.
local function newAtlas(m, engine, mode)
  local atlas, builtFor, regionCount, built, added = {}, nil, nil, nil, nil
  function atlas.keyOf(header) return (added[header] or "") .. numberOf(header) end
  local function build(national)
    local maps = {}
    for _, region in ipairs(engine.regions.list()) do
      buildRegion(m, engine, region, national, atlas.keyOf, maps)
    end
    return maps
  end
  -- A region is added after the game's tables are read.
  local function prepare()
    engine.Encounters.ensureLoaded()
    local tables, count = engine.Encounters._tables, #engine.regions.list()
    if builtFor == tables and regionCount == count then return end
    builtFor, regionCount, built, added = tables, count, {}, addedRegions(engine)
  end
  function atlas.maps()
    prepare()
    local national = mode() == "national"
    built[national] = built[national] or build(national)
    return built[national]
  end
  function atlas.of(header)
    if not (header and header.mapGroup) then return nil end
    local maps = atlas.maps()
    return maps[atlas.keyOf(header)]
  end
  -- The ids of the maps where `species` is a guest.
  function atlas.mapsWith(species)
    local maps, out = atlas.maps(), {}
    for id, header in pairs(engine.Encounters._tables) do
      local fields = header.mapGroup and maps[atlas.keyOf(header)]
      if fields and addsSpecies(header, fields, species) then out[#out + 1] = id end
    end
    return out
  end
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

-- `m`: the mod's modules Guests, shared.Areas and the guests' tables.
-- `engine`: its Bridge, Encounters, Map, Pokemon, Profile and Rng, and
-- `regions` (shared/Regions.lua).  `mode()`: WILD's value.  Both optional:
-- `force`, what a test asks for, and `hours`, TIME OF DAY's slots.
-- Answers the atlas, for the Pokedex.
function Wild.install(m, engine, mode, force, hours)
  local atlas = newAtlas(m, engine, mode)
  wrapRolls(engine, atlas, mode, force or {}, hours)
  wrapBattle(engine, atlas, mode)
  return atlas
end

return Wild
