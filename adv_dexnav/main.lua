-- Advance DexNav: the map's wild Pokemon, for the Gen 3 games.  One of the
-- mods of the Advance Dex pack (docs/dev/split-plan.md); it needs none of the
-- others.
--
--   * DEXNAV: its two screens (src/DexNav.lua), from the START menu, Hoenn's
--     PokeNav (src/PokeNav.lua) or SELECT (src/Select.lua);
--   * DEXNAV CALL: a battle with one of them (src/Call.lua, src/Field.lua);
--   * DEXNAV CHAIN: the same species again and again (src/Chain.lua).
--
-- With Advance Wild it also shows the guests and the hour, and with A Tale
-- Across the Sea who comes at each hour in Johto; with Advance Shiny
-- the chain's rolls follow SHINY ODDS too.
--
-- Its options are on the ADVANCE DEX page of OPTIONS.  Other mods read them
-- through `mod.find("adv_dexnav").exports.option(key)`.

local MODULES = {
  "shared.Engine", "shared.Settings", "shared.OptionsPage", "shared.Areas", "shared.Icons", "shared.MapHours",
  "shared.Paint",
  "shared.Places", "shared.Screens", "shared.SeenWild", "shared.ShinyRoll", "shared.Ways", "shared.WildLink",
  "shared.Regions",
  "Options", "Cursor", "AreaView", "CardView", "DexNav", "Call", "Scaled", "Field", "Chain", "ChainShiny", "PokeNav",
  "Select",
}

-- What the steps below share: `mod`, the modules `m`, `option(key)`,
-- `find(id)`, `wild`, what Advance Wild answers, and `regions`.
local function newApp(mod)
  local src, m = mod.path:gsub("[/\\]", ".") .. ".src.", {}
  for _, name in ipairs(MODULES) do m[name] = require(src .. name) end
  m.Settings = m["shared.Settings"].new(m.Options)
  local app = { mod = mod, m = m, engine = m["shared.Engine"] }
  function app.option(key) return m.Settings.get(mod.save, key) end
  -- What another mod of the pack exports, nil when it is not there.
  function app.find(id)
    local other = mod.find(id)
    return other and other.exports
  end
  app.wild = m["shared.WildLink"].new(function() return app.find("adv_wild") end)
  app.regions = m["shared.Regions"].forMod(mod, app.engine)
  app.mapHours = m["shared.MapHours"].forMod(mod)
  return app
end

-- The mod's rows of the ADVANCE DEX page.
local function installOptions(app)
  local m = app.m
  m["shared.OptionsPage"].add(app.mod, app.engine.module("ui.game3.option_rows"), m.Settings)
end

-- What the map is and has, for the screens.
local function addMap(app, env, parts)
  local Ways, Places, Map, MapHours = app.m["shared.Ways"], app.m["shared.Places"], parts.Map, app.m["shared.MapHours"]
  local function waysOf(header, mark)
    local def = Map.currentDef()
    return Ways.of(header, app.wild.guests(header), app.m["shared.Areas"], app.wild.guestOdds(),
      Ways.landOf(def and tonumber(def.mapType)), mark)
  end
  -- As WILD SCALING, when it is there and on, sends them to a battle.
  local function scaled(ways, header)
    local scaling = app.find("adv_scaling")
    local raise = header and scaling and scaling.wildPreview and scaling.wildPreview(header)
    return app.m.Scaled.ways(ways, raise or nil, Ways.byShare)
  end
  -- `hour`: one of env.parts(), or nil for the game's own.
  function env.ways(hour)
    local lists = app.mapHours.of(Map.current)
    if lists then
      hour = hour or lists.now
      return scaled(MapHours.ways(lists, hour, waysOf), lists.tables[hour])
    end
    local header = Places.wildTable(parts, Map.current)
    return scaled(waysOf(header, app.wild.marker(Map.current, hour or true)), header)
  end
  -- The part of the day it is, nil without a clock, and those there are.
  function env.hour()
    local lists = app.mapHours.of(Map.current)
    if lists then return lists.now end
    return app.wild.hour()
  end
  function env.parts()
    local lists = app.mapHours.of(Map.current)
    return lists and lists.parts or { "day", "night" }
  end
  function env.title() return Places.name(parts, Map.current, Map.currentDef()) end
end

-- What the DexNav asks the engine for (src/DexNav.lua).
local function dexNavEnv(app, parts)
  local m = app.m
  local env = m["shared.Screens"].new(parts, m["shared.Paint"])
  addMap(app, env, parts)
  -- Until installSelect.
  env.select = { get = function() return false end, toggle = function() end }
  function env.random(n) return parts.Rng.Random() % n end
  function env.calls() return app.option("dexnavCall") == "on" end
  function env.around() return m.Field.around(parts, m.Call.RODS) end
  function env.fight(layer, encounter) return m.Field.fight(parts, layer, encounter) end
  function env.chain(species) return app.chain and app.option("dexnavChain") == "on" and app.chain.count(species) end
  return env
end

-- The chain of the same species.  Advance Shiny loads before this mod: it makes
-- the rolls the chain adds, and without it ChainShiny does.
local function installChain(app)
  local parts = app.engine.parts({
    Breeding = "core.game3.breeding",
    Bridge = "core.game3.battle_bridge",
    Map = "core.game3.map",
    Pokemon = "core.game3.pokemon",
    Rng = "core.game3.rng",
    Runtime = "core.game3.runtime",
  })
  if not parts then return end
  local Pokemon, env = parts.Pokemon, {}
  function env.on() return app.option("dexnavChain") == "on" end
  function env.map() return parts.Map.current end
  function env.random(n) return parts.Rng.Random() % n end
  function env.moves(species, level) return (Pokemon.movesAtLevel(species, level)) or {} end
  -- Only the first of a family has the list.
  function env.eggMoves(species) return Pokemon.eggMoves(parts.Breeding.eggSpecies(species)) end
  function env.rolledSpecies(encounter)
    local scaling = app.find("adv_scaling")
    return scaling and scaling.rolledSpecies and scaling.rolledSpecies(encounter)
  end
  local maker = app.m["shared.ShinyRoll"].maker(parts, function() return "game" end)
  local roll = app.m.ChainShiny.roll(maker)
  local function alone() return app.find("adv_shiny") == nil end
  local rolled = app.m["shared.SeenWild"].install(app.mod, app.mod.id, function(encounter)
    local rolls = app.chain.rolls(encounter.species)
    if rolls > 0 and alone() then roll(encounter, rolls) end
  end)
  app.m.ChainShiny.install(parts.Bridge, roll, alone, rolled)
  app.chain = app.m.Chain.install(parts.Bridge, app.mod.events, app.mod.save, env)
end

-- The DexNav and its row in the START menu.
local function installDexNav(app)
  local parts = app.engine.parts(app.m["shared.Screens"].PARTS, app.m["shared.Places"].PARTS, {
    Bag = "core.game3.bag",
    Bridge = "core.game3.battle_bridge",
    FieldMoves = "core.game3.field_moves",
    ItemUse = "core.game3.item_use",
    Map = "core.game3.map",
    Objects = "core.game3.objects",
    Player = "core.game3.player",
    Rng = "core.game3.rng",
    Space = "core.game3.scripting.space",
    StartMenu = "ui.game3.start_menu",
    EmeraldNav = "ui.game3.rse.pokenav.init",
    RubyNav = "ui.game3.rs.pokenav.init",
  })
  if not parts then return end
  parts.regions = app.regions
  local function on() return app.option("dexnav") == "on" end
  local env = dexNavEnv(app, parts)
  app.dexNav = { env = env, open = app.m.DexNav.install(app.m, env, app.mod.hooks, on) }
end

-- The DexNav on SELECT.  After installDexNav, whose screens assign it.
local function installSelect(app)
  local parts = app.engine.parts({
    Field = "core.game3.field",
    Game3 = "core.Game3",
    Link = "core.game3.link",
    Map = "core.game3.map",
    Pike = "core.game3.rse.frontier.pike",
    Player = "core.game3.player",
    Pyramid = "core.game3.rse.frontier.pyramid",
    Runtime = "core.game3.runtime",
    UnionRoom = "core.game3.link.union_room",
  })
  if not (parts and app.dexNav) then return end
  local function on() return app.option("dexnav") == "on" end
  app.dexNav.env.select = app.m.Select.install(parts, app.mod.save, on, app.dexNav.open)
end

-- The DexNav in Hoenn's PokeNav.  After installDexNav, which says how to
-- open it.
local function installPokeNav(app)
  local parts = app.engine.parts({
    EmeraldGfx = "ui.game3.rse.pokenav.gfx",
    Font = "ui.game3.frlg_font",
    MainMenu = "ui.game3.rse.pokenav.main_menu",
    RubyGfx = "ui.game3.rs.pokenav.gfx",
    RubyNav = "ui.game3.rs.pokenav.init",
  })
  if not (parts and app.dexNav) then return end
  local function on() return app.option("dexnav") == "on" end
  app.m.PokeNav.installEmerald(parts, on, app.dexNav.open)
  app.m.PokeNav.installRuby(parts, on, app.dexNav.open)
end

-- What a test can ask, for the debug menu (adv_debug).
local function newTests(app)
  local tests = {}
  if not (app.dexNav and app.chain) then return tests end
  -- The species that live on this map, by the DexNav.
  function tests.species()
    local out, seen = {}, {}
    for _, way in ipairs(app.dexNav.env.ways()) do
      for _, row in ipairs(way.rows) do
        local species = row.lives or row.species
        if not seen[species] then out[#out + 1], seen[species] = species, true end
      end
    end
    return out
  end
  -- The chain with a species on this map.
  tests.chain, tests.setChain = app.chain.count, app.chain.set
  return tests
end

return function(mod)
  local app = newApp(mod)
  installOptions(app)
  installChain(app)
  installDexNav(app)
  installSelect(app)
  installPokeNav(app)
  mod.exports = mod.exports or {}
  app.m.Settings.export(mod.exports, mod.save)
  -- The shiny rolls the chain gives the next one of a species here (Advance
  -- Shiny asks it for the ones seen on the map).
  function mod.exports.chainRolls(species) return app.chain and app.chain.rolls(species) or 0 end
  mod.exports.tests = newTests(app)
end
