-- The game's maps as the warp lists them: by place (the name the map's
-- sign shows), in tabs, towns and routes first.
--
-- Pure: `maps` is the engine's { [id] = def }, `nameOf(id, section)` answers
-- a place's name as the game writes it.
local Places = {}

Places.TABS = {
  rse = { { "towns", "Towns" }, { "routes", "Routes" }, { "places", "Caves and others" } },
  frlg = { { "towns", "Towns" }, { "routes", "Routes" }, { "places", "Caves and others" },
    { "sevii", "Sevii Islands" } },
}

-- FireRed and LeafGreen's map sections of the Sevii Islands (One Island to
-- Birth Island and Navel Rock); 196 is a building of Kanto's.
local SEVII_FIRST, SEVII_LAST = 143, 195
local TOWN, ROUTE = { [1] = true, [2] = true }, { [3] = true, [6] = true }

-- Ruby and Sapphire's Battle Tower past its lobby: with no challenge begun
-- its scripts walk the player to the battle room and stop the game there.
local TOWER = { BATTLE_ROOM = true, CORRIDOR = true, ELEVATOR = true }

-- Those, and the maps no player reaches, are left out.
local function hidden(id)
  return id:find("PROTOTYPE", 1, true) ~= nil or TOWER[id:match("^[RS][UA]_BATTLE_TOWER_(.+)$")] == true
end

-- "LITTLEROOT TOWN" as "Littleroot Town".
function Places.title(name)
  return (tostring(name):gsub("%a[%a\128-\255']*", function(word)
    return word:sub(1, 1):upper() .. word:sub(2):lower()
  end))
end

local function letters(text) return (tostring(text):upper():gsub("[^%w]", "")) end

local function word(token)
  if token:match("^B?%d+[FR]$") then return token end
  return (Places.title(token):gsub("(%a)(%d)", "%1 %2"))
end

-- What sets a map apart in its place: "EM_ROUTE104_PRETTY_PETAL_FLOWER_SHOP"
-- of ROUTE 104 is "Pretty Petal Flower Shop"; the place's own map has the
-- place's name.
function Places.label(id, place)
  local tokens, wanted = {}, letters(place)
  for token in id:gsub("^%u+_", "", 1):gmatch("[^_]+") do tokens[#tokens + 1] = token end
  local joined, from = "", 1
  for i, token in ipairs(tokens) do
    joined = joined .. token
    if joined == wanted then from = i + 1 end
  end
  if from > #tokens then return Places.title(place) end
  local out = {}
  for i = from, #tokens do out[#out + 1] = word(tokens[i]) end
  return table.concat(out, " ")
end

local function tabOf(family, section, types)
  if family == "frlg" and section >= SEVII_FIRST and section <= SEVII_LAST then return "sevii" end
  return types.town and "towns" or types.route and "routes" or "places"
end

-- { name, section, maps = { { id, label } }, types } by place's name.
local function gather(maps, nameOf)
  local byName = {}
  for id, def in pairs(maps) do
    if not hidden(id) then
      local section = tonumber(def.regionMapSectionId) or 0
      local name = nameOf(id, section)
      if not name or name == "" then name = "No name" end
      local place = byName[name] or { name = Places.title(name), section = section, maps = {}, types = {} }
      byName[name] = place
      place.section = math.min(place.section, section)
      place.maps[#place.maps + 1] = { id = id, label = Places.label(id, name) }
      if TOWN[tonumber(def.mapType)] then place.types.town = true end
      if ROUTE[tonumber(def.mapType)] then place.types.route = true end
    end
  end
  return byName
end

-- The place's own map first, then by name.
local function sortMaps(place)
  table.sort(place.maps, function(a, b)
    local ownA, ownB = a.label == place.name, b.label == place.name
    if ownA ~= ownB then return ownA end
    if a.label ~= b.label then return a.label < b.label end
    return a.id < b.id
  end)
end

-- The places of each tab, by the tab's key, in the game's own order.
function Places.group(maps, family, nameOf)
  local tabs = { towns = {}, routes = {}, places = {}, sevii = {} }
  for _, place in pairs(gather(maps, nameOf)) do
    sortMaps(place)
    local tab = tabs[tabOf(family, place.section, place.types)]
    tab[#tab + 1] = place
  end
  for _, tab in pairs(tabs) do
    table.sort(tab, function(a, b)
      if a.section ~= b.section then return a.section < b.section end
      return a.name < b.name
    end)
  end
  return tabs
end

return Places
