-- The Pokedex's AREA page with WILD's guests: a species also shows where the
-- mod put it.
--
-- Ruby, Sapphire and Emerald look the species up in the encounter tables when
-- the page opens (`Area.findMapsWithMon`), so they get tables with the guests
-- in.  FireRed and LeafGreen keep a list of areas per species
-- (`PokedexData.getWildAreasForSpecies`), so theirs are added to it.
local DexAreas = {}

local function hasSpecies(fields, species)
  for _, slots in pairs(fields) do
    for _, slot in ipairs(slots) do if slot.species == species then return true end end
  end
  return false
end

-- A map's table with the guests' slots in place of its own where the species
-- is one of them.
local function withFields(header, fields)
  local out = setmetatable({}, { __index = header })
  for field, slots in pairs(fields) do
    out[field] = setmetatable({ slots = slots }, { __index = header[field] })
  end
  return out
end

-- The maps where a legendary stands, as encounter tables with only it in.
local function addLegends(tables, species, engine, legends)
  local spots, mapId = legends()
  for _, spot in ipairs(spots) do
    if engine.Pokemon.speciesFromName(spot.name) == species then
      local group, num = engine.Catalog.groupNumFor(mapId(spot.map))
      if group then
        tables[group .. ":" .. num] = { mapGroup = group, mapNum = num, land = { slots = { { species = species } } } }
      end
    end
  end
end

-- `engine`: its modules Area, Catalog and Pokemon.  `legends()` answers the
-- spots of the running game and what turns their map's name into its id.
function DexAreas.installHoenn(engine, atlas, enabled, legends)
  local Area = engine.Area
  local find = Area.findMapsWithMon
  function Area.findMapsWithMon(species, ctx)
    if not enabled() then return find(species, ctx) end
    local tables, guests = {}, atlas.maps()
    for key, header in pairs(ctx.encounters) do
      local fields = guests[key]
      tables[key] = fields and hasSpecies(fields, species) and withFields(header, fields) or header
    end
    if legends then addLegends(tables, species, engine, legends) end
    return find(species, setmetatable({ encounters = tables }, { __index = ctx }))
  end
end

-- A map's area on the FireRed Pokedex map, found the way the engine does
-- (PokedexData._buildSpeciesWildAreas).
local function areaFinder(engine)
  local groups = engine.Family.active():groups().groups
  return function(id)
    local group, num = id:match("(%d+):(%d+)")
    group, num = tonumber(group), tonumber(num)
    local maps = (groups[group] or groups[group + 1] or {}).maps
    local name = maps and (maps[num + 1] or maps[num])
    local section = name and engine.Sections.getInfo(nil, name)
    return section and engine.PokedexData._areaData.mapsecToArea[section.id]
  end
end

local function addAreas(own, guests, areaOf, species)
  local out, seen = {}, {}
  local function add(area)
    if area and not seen[area] then seen[area], out[#out + 1] = true, area end
  end
  for _, area in ipairs(own) do add(area) end
  for id, fields in pairs(guests) do
    if hasSpecies(fields, species) then add(areaOf(id)) end
  end
  return out
end

-- `engine`: its modules PokedexData, Family and Sections.
function DexAreas.installKanto(engine, atlas, enabled)
  local PokedexData, areaOf = engine.PokedexData, nil
  local areas = PokedexData.getWildAreasForSpecies
  function PokedexData.getWildAreasForSpecies(species)
    local own = areas(species)
    if not enabled() or engine.Profile.active().family == "rse" then return own end
    areaOf = areaOf or areaFinder(engine)
    return addAreas(own, atlas.maps(), areaOf, tonumber(species))
  end
end

return DexAreas
