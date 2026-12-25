-- The game's maps: their names and their wild Pokemon.
local Places = {}

Places.PARTS = {
  Catalog = "import.gba.map_catalog",
  Encounters = "core.game3.encounters",
  Mapsec = "ui.game3.rse.mapsec",
  Profile = "core.game3.profile",
  Sections = "import.gba.map_sections_extract",
}

-- A map's name as the game writes it, without the floor.  `parts`: the
-- engine's modules, by the names above.
function Places.name(parts, map, def)
  local section = def and def.regionMapSectionId
  if parts.Profile.active().family == "rse" then return parts.Mapsec.name(section) end
  return parts.Sections.getPlaceName(map, section)
end

-- The encounter table of map `id`, nil without one of its own: the engine
-- answers a route's house with the route's.
function Places.wildTable(parts, id)
  local header = parts.Encounters.tableFor(id)
  if not (header and header.mapNum) then return header end
  local group, num = parts.Catalog.groupNumFor(id)
  -- A map another mod adds has no number, but its table goes by its name.
  if not group then return parts.Encounters._tables[id] == header and header or nil end
  return group == header.mapGroup and num == header.mapNum and header or nil
end

return Places
