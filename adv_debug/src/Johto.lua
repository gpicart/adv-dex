-- Johto of "A Tale Across the Sea", as a region of the menu.  That mod draws
-- it itself, from no game: its `exports.regions()` has no row for it and its
-- maps have no section, so its places are named here, by their maps' ids.
local Johto = {}

Johto.ID = "johto"

local PREFIX = "JO_"
local FIRST_BADGE, BADGES = 0x3100, 8 -- that mod's src/JohtoStory.lua, ZEPHYR_BADGE
local TOWN = { [1] = true, [2] = true }

function Johto.owns(mapId) return tostring(mapId):sub(1, #PREFIX) == PREFIX end

-- "JO_NEW_BARK_NEIGHBORS": what is left of the id without `last`.
local function root(id, last) return (id:gsub("_" .. last .. "$", "")) end

-- The town whose name the map's id begins with, as an id.
local function townOf(id, maps)
  for town, def in pairs(maps) do
    if Johto.owns(town) and TOWN[tonumber(def.mapType)] then
      local start = root(root(town, "CITY"), "TOWN") .. "_"
      if id:sub(1, #start) == start then return town end
    end
  end
end

-- The place of a map: its town, or its own name without the floor.
function Johto.nameOf(id, maps)
  local place = townOf(id, maps) or root(id, "B?%d+F")
  return (place:sub(#PREFIX + 1):gsub("_", " "))
end

-- The region's row, nil when the running game has no Johto.  `parts`: the
-- engine's Flags and Space.
function Johto.row(parts, maps)
  local isThere = false
  for id in pairs(maps) do isThere = isThere or Johto.owns(id) end
  if not isThere then return nil end
  local row = { id = Johto.ID, name = "JOHTO", family = Johto.ID, owns = Johto.owns }
  function row.hasBadge(i) return parts.Flags.getFlag(parts.Space.getStore(), nil, FIRST_BADGE + i - 1) == true end
  function row.setBadge(i, on) parts.Flags.setFlag(parts.Space.getStore(), nil, FIRST_BADGE + i - 1, on ~= false) end
  function row.badges()
    local count = 0
    for i = 1, BADGES do count = count + (row.hasBadge(i) and 1 or 0) end
    return count
  end
  return row
end

return Johto
