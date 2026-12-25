-- What a test can ask of the mod: `exports.tests`, read by the debug menu
-- (adv_debug).  Nothing here is part of the game: it changes the save or,
-- for what waits for its moment, a mark that goes when the game is closed.
local Tests = {}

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
  local tests = {}
  if app.dexNav and app.chain then navTests(app, tests) end
  if app.models then modelTests(app, tests) end
  return tests
end

return Tests
