-- The page of the Advance Dex pack: what its tests change.  They go through
-- the mods' own `exports.tests`, joined by src/DexMods.lua; a mod that is not
-- installed takes its rows with it.
local MODULE = ...
local List = require(MODULE:gsub("DexPage$", "List"))
local Number = require(MODULE:gsub("DexPage$", "Number"))
local Names = require(MODULE:gsub("DexPage$", "Names"))
local DexMods = require(MODULE:gsub("DexPage$", "DexMods"))

local DexPage = {}

DexPage.ORDER = 72

-- By which the event islands remember that theirs was caught or fainted.
-- Ruby and Sapphire's Southern Island has one flag for both.
DexPage.ISLANDS = {
  emerald = { "FLAG_CAUGHT_LATIAS_OR_LATIOS", "FLAG_DEFEATED_LATIAS_OR_LATIOS", "FLAG_CAUGHT_LUGIA",
    "FLAG_DEFEATED_LUGIA", "FLAG_CAUGHT_HO_OH", "FLAG_DEFEATED_HO_OH", "FLAG_CAUGHT_MEW", "FLAG_DEFEATED_MEW",
    "FLAG_BATTLED_DEOXYS", "FLAG_DEFEATED_DEOXYS" },
  ruby = { 206 }, sapphire = { 206 },
  firered = { "FLAG_FOUGHT_LUGIA", "FLAG_LUGIA_FLEW_AWAY", "FLAG_FOUGHT_HO_OH", "FLAG_HO_OH_FLEW_AWAY",
    "FLAG_FOUGHT_DEOXYS", "FLAG_DEOXYS_FLEW_AWAY" },
}
DexPage.ISLANDS.leafgreen = DexPage.ISLANDS.firered

local function onOff(on) return on and "On" or "Off", on and "green" or nil end

-- ------------------------------------------------------------- wild ones

local function forceRow(force, key, label)
  local value, colour = onOff(force[key])
  return { label = label, value = value, colour = colour,
    action = function() force[key] = not force[key] or nil end }
end

local function openChain(env, tests)
  env.menu:push(List.new({
    title = "DexNav's chain", hint = "A: set its number   B: back", empty = "No wild Pokemon on this map",
    rows = function()
      local rows = {}
      for i, species in ipairs(tests.species()) do
        local name, count = env.parts.Pokemon.name(species), tests.chain(species)
        rows[i] = { label = name, value = count > 0 and count or nil, colour = "green", action = function()
          env.menu:push(Number.new({ title = name, label = "Chain", value = count, min = 0, max = 999,
            onSet = function(n)
              env.touch()
              tests.setChain(species, n)
            end }))
        end }
      end
      return rows
    end,
  }))
end

local function chainRow(env, exports)
  local on = exports.option("dexnavChain") == "on"
  return { label = "DexNav's chain", value = on and "This map" or "DEXNAV CHAIN is off", action = function(list)
    if not on then return list:say("Turn DEXNAV CHAIN on first", "red") end
    openChain(env, exports.tests)
  end }
end

-- ------------------------------------------------------------ legendaries

local function goToLegend(env, tests, name)
  env.touch()
  local spot = tests.callLegend(name)
  env.menu:leave()
  env.world.warp(tests.legendMap(spot), spot.x, spot.y + 1, "up")
end

local function openLegends(env, exports)
  local tests = exports.tests
  env.menu:push(List.new({
    title = "Go to a legendary", hint = "A: go, it will be there   B: back", empty = "None with WILD on GAME",
    rows = function()
      local rows = {}
      for i, spot in ipairs(exports.legends()) do
        local id = tests.legendMap(spot)
        local def = env.world.maps()[id]
        rows[i] = { label = Names.title((spot.name:gsub("_", "-"))),
          value = Names.title(env.world.nameOf(id, def and def.regionMapSectionId)),
          action = function() goToLegend(env, tests, spot.name) end }
      end
      return rows
    end,
  }))
end

local function bringBack(env, tests, list)
  env.touch()
  tests.forgetLegends()
  local store = env.parts.Space.getStore()
  for _, region in ipairs(env.world.regions.list()) do
    for _, flag in ipairs(DexPage.ISLANDS[region.game]) do
      env.parts.Flags.setFlag(store, nil, assert(region.flag(flag), flag), false)
    end
  end
  list:say("They are back from the next map on")
end

-- ------------------------------------------------- the Pokedex, the items

local function openModels(env, tests)
  env.menu:push(List.new({
    title = "Pokedex models", hint = "A: give or take away   B: back",
    rows = function()
      local rows = {}
      for i, model in ipairs(tests.models) do
        local has = tests.hasModel(model.style)
        rows[i] = { label = model.name, value = has and "Yes" or "No", colour = has and "green" or nil,
          action = function()
            env.touch()
            tests.setModel(model.style, not has)
          end }
      end
      return rows
    end,
  }))
end

-- Every species, the region's first and in the region's order.
function DexPage.order(Dex)
  local out, place = {}, {}
  for species = 1, Dex.NATIONAL_MAX do
    out[species] = species
    place[species] = Dex.regionalNumber(species) or Dex.NATIONAL_MAX + species
  end
  table.sort(out, function(a, b) return place[a] < place[b] end)
  return out
end

-- Exactly the first `count` caught.  Those seen stay seen.
function DexPage.catchUpTo(Dex, dex, count)
  dex.caught = {}
  dex.owned = dex.caught
  for i, species in ipairs(DexPage.order(Dex)) do
    if i > count then break end
    Dex.setCaught(dex, species)
  end
end

local function caughtRow(env)
  local Dex, dex = env.parts.Dex, env.parts.Runtime.getSession().dex
  local count = Dex.countCaught(dex, "national")
  return { label = "Caught, from the first", value = count, action = function()
    env.menu:push(Number.new({ title = "Caught, from the first", label = "Caught (the others not)",
      value = count, min = 0, max = Dex.NATIONAL_MAX,
      onSet = function(n)
        env.touch()
        DexPage.catchUpTo(Dex, dex, n)
      end }))
  end }
end

local function itemsRow(env, tests)
  local Bag, bag = env.parts.Bag, env.parts.Runtime.getSession().bag
  local missing = {}
  for _, id in ipairs(tests.evoItems) do if not Bag.has(bag, id, 1) then missing[#missing + 1] = id end end
  local all = #tests.evoItems
  return { label = "Evolution items", value = ("%d of %d"):format(all - #missing, all), action = function(list)
    if #missing == 0 then return list:say("The bag has one of each") end
    env.touch()
    for _, id in ipairs(missing) do
      if not Bag.add(bag, id, 1) then return list:say("The bag is full", "red") end
    end
    list:say("One of each in the bag")
  end }
end

-- ---------------------------------------------------------------- the tab

local function legendRows(env, exports)
  return { label = "Go to a legendary", value = #exports.legends(), action = function() openLegends(env, exports) end },
    { label = "Bring every legendary back", action = function(list) bringBack(env, exports.tests, list) end }
end

-- What each mod offers, in the page's order.
function DexPage.rows(env, exports)
  local tests, rows = exports.tests or {}, {}
  local function add(...) for _, row in ipairs({ ... }) do rows[#rows + 1] = row end end
  if tests.wild then add(forceRow(tests.wild, "guests", "Guests on every encounter")) end
  if tests.shiny then add(forceRow(tests.shiny, "shiny", "Next wild one shiny")) end
  if tests.chain then add(chainRow(env, exports)) end
  if tests.callLegend then add(legendRows(env, exports)) end
  if tests.models then add({ label = "Pokedex models", action = function() openModels(env, tests) end }) end
  if next(tests) then add(caughtRow(env)) end
  if tests.evoItems then add(itemsRow(env, tests)) end
  return rows
end

-- The page for src/ModPage.lua.  `world` as src/World.lua makes it.
function DexPage.new(menu, parts, world)
  local env = { menu = menu, parts = parts, world = world, touch = function() world.touch() end }
  return { exports = DexMods.exports, order = DexPage.ORDER, label = "Advance Dex",
    tests = function(exports) return DexPage.rows(env, exports) end }
end

return DexPage
