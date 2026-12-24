-- What a test can ask of the mod: `exports.tests`, read by the debug menu
-- (adv_debug).  Nothing here is part of the game: it changes the save or,
-- for what waits for its moment, a mark that goes when the game is closed.
local Tests = {}

local function legendTests(app, tests)
  local Legends = app.m.Legends
  -- The map's id of one of `exports.legends()`.
  function tests.legendMap(spot) return app.legendsEnv.mapId(spot.map) end
  -- It stands there when the map is entered next, caught before or not.
  function tests.callLegend(name) return Legends.call(app.legendsEnv, app.spots(), name) end
  -- Those that were caught stand on their spots again.
  function tests.forgetLegends() Legends.forget(app.legendsEnv, app.spots()) end
end

local function navTests(app, tests)
  -- The species of this map, by the DexNav.
  function tests.species()
    local out, seen = {}, {}
    for _, way in ipairs(app.dexNav.env.ways()) do
      for _, row in ipairs(way.rows) do
        if not seen[row.species] then out[#out + 1], seen[row.species] = row.species, true end
      end
    end
    return out
  end
  -- The chain with a species on this map.
  tests.chain, tests.setChain = app.chain.count, app.chain.set
end

local function modelTests(app, tests)
  local Models = app.m["dex.Models"]
  -- The Pokedex's models that are items: { style, number, name, badges }.
  tests.models = Models.ROWS
  function tests.hasModel(style) return Models.owns(app.models, style) end
  function tests.setModel(style, on) Models.set(app.models, style, on, app.look) end
end

-- `app` as main.lua makes it.  A part the running game does not have is left
-- out, and its tests with it.
function Tests.new(app)
  -- force.guests: every encounter is with the guests' table;
  -- force.shiny: the next wild Pokemon is shiny, once.
  local tests = { force = app.force, evoItems = app.m.EvoShop.ITEMS }
  if app.legendsEnv then legendTests(app, tests) end
  if app.dexNav and app.chain then navTests(app, tests) end
  if app.models then modelTests(app, tests) end
  return tests
end

return Tests
