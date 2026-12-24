-- Warp to map: the places (src/Places.lua) in tabs, a place's maps, and the
-- way there (src/Landing.lua says where on the map).
local MODULE = ...
local List = require(MODULE:gsub("Warp$", "List"))
local Names = require(MODULE:gsub("Warp$", "Names"))
local Places = require(MODULE:gsub("Warp$", "Places"))
local Landing = require(MODULE:gsub("Warp$", "Landing"))

local Warp = {}

Warp.ORDER = 10
Warp.HINT = "A: go   LEFT/RIGHT: page   B: back"
Warp.TABS_HINT = "A: go   %s: tab   LEFT/RIGHT: page   B: back"

-- Goes to map `id`, out of every menu.  `env` as main.lua makes it.
function Warp.go(menu, env, id)
  local ground, fly, doors = env.ground(id)
  assert(ground, "the map has no layout")
  local x, y = Landing.find(ground, fly, doors)
  assert(x, "no room to stand there")
  env.touch()
  menu:leave()
  env.warp(id, x, y)
end

local function openPlace(menu, env, place)
  menu:push(List.new({
    title = place.name, hint = Warp.HINT,
    rows = function()
      local rows = {}
      for i, map in ipairs(place.maps) do
        rows[i] = { label = map.label, action = function() Warp.go(menu, env, map.id) end }
      end
      return rows
    end,
  }))
end

local function placeRow(menu, env, place)
  local many = #place.maps > 1
  return {
    label = place.name, value = many and #place.maps .. " maps" or nil,
    action = function()
      if many then openPlace(menu, env, place) else Warp.go(menu, env, place.maps[1].id) end
    end,
  }
end

local function open(menu, env, state)
  local tabs = Places.TABS[env.family()]
  local groups, labels = Places.group(env.maps(), env.family(), env.nameOf), {}
  for i, tab in ipairs(tabs) do labels[i] = tab[2] end
  menu:push(List.new({
    title = "Warp to map", hint = Warp.TABS_HINT:format(env.tabKey()), tabs = labels, tab = state.tab,
    onTab = function(tab) state.tab = tab end,
    rows = function(list)
      local rows = {}
      for i, place in ipairs(groups[tabs[list.tab][1]]) do rows[i] = placeRow(menu, env, place) end
      return rows
    end,
  }))
end

function Warp.install(menu, env)
  local state = { tab = 1 }
  menu:add({ order = Warp.ORDER, label = "Warp to map",
    value = function() return Names.title(env.here()) end,
    action = function() open(menu, env, state) end })
end

return Warp
