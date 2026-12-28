-- Advance Wild: the Pokemon a version lacks, in the wild, for the Gen 3
-- games.  One of the mods of the Advance Dex pack (docs/dev/split-plan.md); it
-- needs none of the others.
--
--   * WILD: the species the player's version lacks, as guests on its maps
--     (src/Wild.lua, src/Guests.lua, src/guests/), and in the Pokedex's AREA
--     page (src/DexAreas.lua); on NATIONAL the other regions' too
--     (src/national/), with the National Pokedex from the start
--     (src/NationalDex.lua);
--   * TIME OF DAY: which of them come out by day and by night (src/Hours.lua,
--     src/HourTables.lua), by Advance Day's clock or Hoenn's;
--   * the legendaries (src/legends/): on the map (src/Legends.lua,
--     src/LegendArt.lua), the event islands' tickets (src/Tickets.lua), and
--     Kanto's three beasts, one after the other (src/Beasts.lua).
--
-- Its options are on the ADVANCE DEX page of OPTIONS.  Other mods read them
-- through `mod.find("adv_wild").exports.option(key)`, and what the map has now
-- through the rest of `exports` (exportAll, below).

local MODULES = {
  "shared.Engine", "shared.Settings", "shared.OptionsPage", "shared.Areas", "shared.ScriptRows", "shared.Story",
  "shared.MapHours", "shared.Regions",
  "Options", "Guests", "guests.Hoenn", "guests.Kanto", "national.Hoenn", "national.Kanto", "Wild",
  "Hours", "HourTables", "DexAreas", "NationalDex",
  "legends.Hoenn", "legends.Kanto", "LegendArt", "Legends", "Tickets", "Beasts",
}

-- What the steps below share: `mod`, the modules `m`, `option(key)` and
-- `force`, what a test asks for (`exports.tests`).
local function newApp(mod)
  local src, m = mod.path:gsub("[/\\]", ".") .. ".src.", {}
  for _, name in ipairs(MODULES) do m[name] = require(src .. name) end
  m.Settings = m["shared.Settings"].new(m.Options)
  local app = { mod = mod, m = m, engine = m["shared.Engine"], force = {} }
  function app.option(key) return m.Settings.get(mod.save, key) end
  -- What another mod exports, nil when it is not there.
  function app.find(id)
    local other = mod.find(id)
    return other and other.exports
  end
  app.regions = m["shared.Regions"].forMod(mod, app.engine)
  app.mapHours = m["shared.MapHours"].forMod(mod)
  return app
end

-- The mod's rows of the ADVANCE DEX page.
local function installOptions(app)
  local m = app.m
  m["shared.OptionsPage"].add(app.mod, app.engine.module("ui.game3.option_rows"), m.Settings, nil, function(key)
    if key == "timeOfDay" and app.option(key) == "on" and not app.hasClock() then return "NO CLOCK" end
  end)
end

-- What the legendaries' steps ask the engine for (src/Legends.lua,
-- src/Tickets.lua and src/Beasts.lua say what each entry is).
local function legendsEnv(app, parts)
  local env = app.m["shared.Story"].new(parts)
  env.Objects, env.save, env.ScriptRows, env.called = parts.Objects, app.mod.save, app.m["shared.ScriptRows"], {}
  env.graphicsId = app.m.LegendArt.graphicsId
  function env.caught(name) return parts.Dex.isCaught(env.session().dex, env.species(name)) end
  return env
end

-- With WILD's value, and who is left to the other region.
local function addWild(app, env)
  local progress = env.state
  function env.state()
    local state = progress()
    if state then state.wild, state.across = app.option("wild"), env.across end
    return state
  end
  return env
end

-- The legendaries on the map, the event islands' tickets and the beasts.
-- Each region is asked for by its id, so both can be installed.
local function installLegends(app)
  local parts = app.engine.parts(app.m["shared.Story"].PARTS, {
    Dex = "core.game3.dex",
    Objects = "core.game3.objects",
    OwSprites = "core.game3.ow_sprites",
    Roamer = "core.game3.roamer",
  })
  if not parts then return end
  local m, env, events, homes = app.m, legendsEnv(app, parts), app.mod.events, {}
  app.legendsEnv, app.spots = env, {}
  m.LegendArt.install(parts, function() return love and love.timer and love.timer.getTime() or 0 end)
  for _, region in ipairs({ m["legends.Hoenn"], m["legends.Kanto"] }) do
    local home = addWild(app, m["shared.Story"].of(env, app.regions, region.ID))
    m.Legends.install(home, events, region.SPOTS)
    m.Tickets.install(home, events, region)
    homes[region.ID] = { env = home, spots = region.SPOTS }
    for _, spot in ipairs(region.SPOTS) do app.spots[#app.spots + 1] = spot end
  end
  local kanto = homes[m["legends.Kanto"].ID].env
  function kanto.isHere() return app.regions.list()[1].id == kanto.region end
  m.Beasts.install(kanto, events, parts.Roamer)
  -- Every region's, the player's first.
  function app.legends()
    local out = {}
    for _, region in ipairs(app.regions.list()) do
      local home = homes[region.id]
      for _, spot in ipairs(m.Legends.spots(home.env, home.spots)) do out[#out + 1] = spot end
    end
    return out
  end
end

-- The clock of TIME OF DAY: Advance Day's; without it Hoenn's own, with the
-- same hours of night.  FireRed and LeafGreen have none.
local function installClock(app)
  local parts = app.engine.parts({
    Profile = "core.game3.profile", Rtc = "core.game3.rtc", Runtime = "core.game3.runtime",
  })
  local function advDay()
    local other = app.find("adv_day")
    return other and other.isNight and other
  end
  local function hoenn() return parts and parts.Profile.active().family == "rse" end
  function app.hasClock() return (advDay() or hoenn()) and true or false end
  function app.isNight()
    local day, session = advDay(), parts and parts.Runtime.getSession()
    if day then return day.isNight() end
    if not (session and hoenn()) then return nil end
    local hour = parts.Rtc.calcLocalTime(session).hours
    return hour >= 20 or hour < 4
  end
end

-- What TIME OF DAY asks the game for (src/HourTables.lua).
local function hoursEnv(app, parts)
  local env, sides = {}, nil
  -- Towns, cities, routes and the sea, by pret's MAP_TYPE_*.
  local OPEN_SKY = { [1] = true, [2] = true, [3] = true, [6] = true }
  function env.hour()
    if app.option("timeOfDay") == "off" then return nil end
    local night = app.isNight()
    if night == nil then return nil end
    return night and "night" or "day"
  end
  function env.sides()
    sides = sides or app.m.Hours.sides(parts.Pokemon.speciesFromName)
    return sides
  end
  function env.outdoors(mapId)
    local game = parts.Runtime._game
    local def = game and game.data.maps[mapId]
    if not (def and OPEN_SKY[tonumber(def.mapType)]) then return false end
    return app.mapHours.of(mapId) == nil -- its own lists say who comes at each hour
  end
  function env.random(n) return parts.Rng.Random() % n end
  return env
end

-- The guests in the wild, and them and the legendaries in the Pokedex.
local function installWild(app)
  local parts = app.engine.parts({
    Bridge = "core.game3.battle_bridge",
    Encounters = "core.game3.encounters",
    Map = "core.game3.map",
    Pokemon = "core.game3.pokemon",
    Profile = "core.game3.profile",
    Rng = "core.game3.rng",
    PokedexData = "core.game3.pokedex_data",
    Family = "import.gba.family",
    Sections = "import.gba.map_sections_extract",
    Area = "ui.game3.rse.pokedex_area",
    Catalog = "import.gba.map_catalog",
    Runtime = "core.game3.runtime",
  })
  if not parts then return end
  parts.regions = app.regions
  local function mode() return app.option("wild") end
  local function enabled() return mode() ~= "game" end
  app.hours = app.m.HourTables.new(app.m, hoursEnv(app, parts))
  app.atlas = app.m.Wild.install(app.m, parts, mode, app.force, app.hours)
  app.m.DexAreas.installHoenn(parts, app.atlas, enabled, app.legends)
  app.m.DexAreas.installKanto(parts, app.atlas, enabled, app.legends)
end

-- The National Pokedex from the start, with WILD on NATIONAL.
local function installNationalDex(app)
  local parts = app.engine.parts({
    Dex = "core.game3.dex",
    PokedexData = "core.game3.pokedex_data",
    Evolution = "core.game3.evolution",
    HoennDex = "ui.game3.rse.pokedex",
    KantoDex = "ui.game3.pokedex",
    Summary = "ui.game3.summary_menu",
    RubySummary = "ui.game3.rs.summary_menu",
  })
  if parts then app.m.NationalDex.install(parts, function() return app.option("wild") == "national" end) end
end

-- What a test can ask, for the debug menu (adv_debug).  It changes the save
-- or, for what waits for its moment, a mark that goes when the game is closed.
local function newTests(app)
  -- wild.guests: every encounter is with the guests' table.
  local tests, Legends, env = { wild = app.force }, app.m.Legends, app.legendsEnv
  if not env then return tests end
  -- The map's id of one of `exports.legends()`.
  function tests.legendMap(spot) return spot.map end
  -- It stands there when the map is entered next, caught before or not.
  function tests.callLegend(name) return Legends.call(env, app.legends(), name) end
  -- Those that were caught stand on their spots again.
  function tests.forgetLegends() Legends.forget(env, app.spots) end
  return tests
end

-- Where WILD puts a species, as a guest or standing.
local function mapsOf(app, species)
  if not app.atlas or app.option("wild") == "game" then return {} end
  local out = app.atlas.mapsWith(species)
  for _, spot in ipairs(app.legends and app.legends() or {}) do
    if app.legendsEnv.species(spot.name) == species then out[#out + 1] = spot.map end
  end
  return out
end

-- The mods that read these go through src/shared/WildLink.lua.
local function exportAll(exports, app)
  app.m.Settings.export(exports, app.mod.save)
  -- WILD's guests by map number: { land = slots, fishing = slots ... }.  Those
  -- of a region that "A Tale Across the Sea" adds have its name in front,
  -- because its numbers are also other maps': ask by the map's table instead.
  function exports.guests() return app.atlas and app.atlas.maps() or {} end
  function exports.guestsOf(header) return app.atlas and app.atlas.of(header) end
  -- The ids of the maps where WILD puts a species.
  exports.mapsOf = function(species) return mapsOf(app, species) end
  -- One encounter in this many is a guest.
  exports.guestOdds = app.m.Wild.GUEST_ODDS
  -- The legendaries' spots of the running game (src/legends/).
  function exports.legends() return app.legends and app.legends() or {} end
  -- "night" or "day", nil when the hour does not count.
  function exports.hour() return app.hours and app.hours.hour() end
  -- Marks a map's Pokemon by the hour (src/HourTables.lua).
  function exports.marker(mapId, now) return app.hours and app.hours.marker(mapId, now) end
  exports.tests = newTests(app)
end

return function(mod)
  local app = newApp(mod)
  installOptions(app)
  installLegends(app)
  installClock(app)
  installWild(app)
  installNationalDex(app)
  mod.exports = mod.exports or {}
  exportAll(mod.exports, app)
end
