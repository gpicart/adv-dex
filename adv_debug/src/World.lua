-- What the warp needs of the engine: its maps, their names and ground, and
-- the warp itself.  `parts` are the engine's modules (main.lua).
local Johto = require((...):gsub("World$", "Johto"))

local World = {}

-- { [y * width + x] = true } for every door, person and script cell.
local function takenCells(def)
  local taken = {}
  for _, field in ipairs({ "warps", "objects", "coordEvents" }) do
    for _, event in ipairs(def[field] or {}) do
      if event.x and event.y then taken[event.y * def.width + event.x] = true end
    end
  end
  return taken
end

-- The map as src/Landing.lua reads it, nil with no layout.
function World.ground(def, layout, tiles)
  if not layout then return nil end
  local taken = takenCells(def)
  return {
    width = def.width, height = def.height,
    land = function(x, y)
      local tile = layout:collAt(x, y)
      return tiles.isWalkable(tile) and not tiles.isLedge(tile)
    end,
    water = function(x, y) return tiles.isWater(layout:collAt(x, y)) end,
    taken = function(x, y) return taken[y * def.width + x] == true end,
  }
end

-- Where Fly lands on map `id`, when it does.
local function flySpot(parts, id)
  if not parts.Field.flyDestinationsMounted() then return nil end
  for _, row in pairs(parts.Field._flyBaked) do
    if row.map == id then return row end
  end
end

-- `regions`: src/shared/Regions.lua's.
function World.new(parts, regions)
  local world = { regions = regions }
  local function game() return parts.Runtime._game end
  function world.family() return parts.Profile.active().family == "rse" and "rse" or "frlg" end
  -- FireRed and LeafGreen open their HELP with L and R.
  function world.tabKey() return world.family() == "rse" and "L/R" or "SELECT" end
  function world.maps() return game().data.maps end
  function world.nameOf(id, section)
    if Johto.owns(id) then return Johto.nameOf(id, world.maps()) end
    if world.family() == "rse" then return parts.Mapsec.name(section) end
    return parts.Sections.getPlaceName(id, section)
  end
  -- The regions as the menu lists them, the player's first.
  function world.places()
    local out, johto = {}, Johto.row(parts, world.maps())
    for i, region in ipairs(regions.list()) do out[i] = region end
    if johto then table.insert(out, Johto.owns(parts.Map.current) and 1 or #out + 1, johto) end
    return out
  end
  function world.here()
    local def = parts.Map.currentDef()
    return world.nameOf(parts.Map.current, def and def.regionMapSectionId) or ""
  end
  function world.ground(id)
    local def = world.maps()[id]
    local layout = parts.Map.ensureMidLayout(game(), id, def)
    return World.ground(def, layout, parts.Tiles), flySpot(parts, id), def.warps or {}
  end
  function world.warp(id, x, y, facing)
    assert(parts.Warp.request(parts.Runtime._mod, game(), id, x, y, facing or "down"))
  end
  return world
end

return World
