-- Advance Dex: the whole Pokedex in one save, without trades, for the Gen 3
-- games (docs/dev/dex-plan.md).
--
--   * the options on an ADVANCE DEX page of the game's OPTIONS screen
--     (src/OptionsPage.lua), their values kept per save in the mod's save
--     bucket (src/Settings.lua);
--   * TRADE EVOS: trade evolutions by level or with the item, no trade
--     (src/TradeEvos.lua);
--   * SHINY ODDS: an extra shiny roll wherever a Pokemon is made
--     (src/Shiny.lua);
--   * WILD: the species the player's version lacks, as guests on its maps
--     (src/Wild.lua, src/Guests.lua, src/guests/), and in the Pokedex's AREA
--     page (src/DexAreas.lua); on NATIONAL the other regions' too
--     (src/national/), with the National Pokedex from the start
--     (src/NationalDex.lua);
--   * the evolution items at the department store (src/EvoShop.lua);
--   * the legendaries (src/legends/): on the map (src/Legends.lua,
--     src/LegendArt.lua), and the event islands' tickets (src/Tickets.lua).
--
-- Other mods read the options through
-- `mod.find("adv_dex").exports.option(key)`.

local MODULES = {
  "Settings", "OptionsPage", "TradeEvos", "Shiny", "Guests", "guests.Hoenn", "guests.Kanto",
  "national.Hoenn", "national.Kanto", "Wild", "DexAreas", "NationalDex", "EvoShop",
  "legends.Hoenn", "LegendArt", "Legends", "Tickets",
}

-- The mod's own modules by name; `src` is the folder as `require` takes it.
local function loadModules(src)
  local m = {}
  for _, name in ipairs(MODULES) do m[name] = require(src .. name) end
  return m
end

-- One of the engine's modules, nil when it is not there (off a Gen 3 boot).
local function engine(name)
  local ok, module = pcall(require, "src." .. name)
  return ok and module or nil
end

-- Several of them, `paths` by the name a step gives each; nil when one is
-- missing.
local function engineParts(paths)
  local parts = {}
  for name, path in pairs(paths) do
    parts[name] = engine(path)
    if not parts[name] then return nil end
  end
  return parts
end

-- What the steps below share: `mod`, the modules `m` and `option(key)`.
local function newApp(mod)
  local m = loadModules(mod.path:gsub("[/\\]", ".") .. ".src.")
  local app = { mod = mod, m = m }
  function app.option(key) return m.Settings.get(mod.save, key) end
  return app
end

-- The ADVANCE DEX page and its rows.
local function installOptions(app)
  local mod, m = app.mod, app.m
  local optionRows = engine("ui.game3.option_rows")
  if optionRows then m.OptionsPage.install(optionRows, m.Settings) end
  mod.hooks:wrap("ui.options.rows", function(next, game, rows)
    rows = next(game, rows)
    if type(rows) ~= "table" then return rows end
    return m.OptionsPage.append(rows, m.Settings, mod.save)
  end)
end

-- Trade evolutions without a trade.
local function installTradeEvos(app)
  local parts = engineParts({
    Evolution = "core.game3.evolution",
    Items = "core.game3.items_data",
    Pokemon = "core.game3.pokemon",
    Profile = "core.game3.profile",
  })
  if parts then app.m.TradeEvos.install(parts, function() return app.option("tradeEvos") == "on" end) end
end

-- What they ask for, on sale at the department store.
local function installEvoShop(app)
  local parts = engineParts({ Marts = "core.game3.marts", Profile = "core.game3.profile" })
  if not parts then return end
  app.mod.content.items:patch("MOON_STONE", app.m.EvoShop.MOON_STONE)
  app.m.EvoShop.install(parts, function() return app.option("tradeEvos") == "on" end)
end

-- The extra shiny roll.
local function installShiny(app)
  local parts = engineParts({
    Bridge = "core.game3.battle_bridge",
    Breeding = "core.game3.breeding",
    Party = "core.game3.party",
    Pokemon = "core.game3.pokemon",
    Rng = "core.game3.rng",
    Roamer = "core.game3.roamer",
    Runtime = "core.game3.runtime",
  })
  if parts then app.m.Shiny.install(parts, function() return app.option("shinyOdds") end) end
end

-- What the legendaries' steps ask the engine for (src/Legends.lua and
-- src/Tickets.lua say what each entry is).
local function legendsEnv(app, parts)
  local Space, Flags, Profile = parts.Space, parts.Flags, parts.Profile
  local env = { Objects = parts.Objects, save = app.mod.save }
  local PREFIX = { emerald = "EM_", ruby = "RU_", sapphire = "SA_" }
  local function idOf(name) return parts.Pokemon.speciesFromName(name) end
  function env.bundle() return Space.bundle end
  function env.mapId(name) return (PREFIX[Profile.active().id] or "") .. name end
  env.species, env.graphicsId = idOf, app.m.LegendArt.graphicsId
  function env.flagId(flag) return tonumber(flag) or Flags.active().IDS[flag] end
  function env.getFlag(id) return Flags.getFlag(Space.getStore(), nil, id) end
  function env.clearFlag(id) Flags.setFlag(Space.getStore(), nil, id, false) end
  function env.caught(name) return parts.Dex.isCaught(parts.Runtime.getSession().dex, idOf(name)) end
  function env.toText(ascii) return parts.TextIR.fromAscii(ascii) end
  function env.state()
    return { game = Profile.active().id, wild = app.option("wild"),
      badges = Flags.countBadges(Space.getStore()), league = env.getFlag(env.flagId("FLAG_SYS_GAME_CLEAR")) }
  end
  return env
end

-- The legendaries on the map and the event islands' tickets.
local function installLegends(app)
  local parts = engineParts({
    Dex = "core.game3.dex",
    Flags = "core.game3.scripting.flags",
    Objects = "core.game3.objects",
    OwSprites = "core.game3.ow_sprites",
    Pokemon = "core.game3.pokemon",
    Profile = "core.game3.profile",
    Runtime = "core.game3.runtime",
    Space = "core.game3.scripting.space",
    TextIR = "core.game3.scripting.text_ir",
  })
  if not parts then return end
  local m, env, Hoenn = app.m, legendsEnv(app, parts), app.m["legends.Hoenn"]
  m.LegendArt.install(parts, function() return love and love.timer and love.timer.getTime() or 0 end)
  m.Legends.install(env, app.mod.events, Hoenn.SPOTS)
  m.Tickets.install(env, app.mod.events, Hoenn)
  function app.legends()
    local ours = parts.Profile.active().family == "rse"
    return ours and m.Legends.spots(Hoenn.SPOTS, env.state()) or {}, env.mapId
  end
end

-- The guests in the wild, and them and the legendaries in the Pokedex.
local function installWild(app)
  local parts = engineParts({
    Encounters = "core.game3.encounters",
    Pokemon = "core.game3.pokemon",
    Profile = "core.game3.profile",
    Rng = "core.game3.rng",
    PokedexData = "core.game3.pokedex_data",
    Family = "import.gba.family",
    Sections = "import.gba.map_sections_extract",
    Area = "ui.game3.rse.pokedex_area",
    Catalog = "import.gba.map_catalog",
  })
  if not parts then return end
  local function mode() return app.option("wild") end
  local function enabled() return mode() ~= "game" end
  app.atlas = app.m.Wild.install(app.m, parts, mode)
  app.m.DexAreas.installHoenn(parts, app.atlas, enabled, app.legends)
  app.m.DexAreas.installKanto(parts, app.atlas, enabled)
end

-- The National Pokedex from the start, with WILD on NATIONAL.
local function installNationalDex(app)
  local parts = engineParts({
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

local function exportAll(exports, app)
  local mod, Settings = app.mod, app.m.Settings
  exports.Settings = Settings
  exports.option = app.option
  -- WILD's guests by map number: { land = slots, fishing = slots ... }.
  exports.guests = function() return app.atlas and app.atlas.maps() or {} end
  -- The legendaries' spots of the running game (src/legends/).
  exports.legends = function() return app.legends and (app.legends()) or {} end
  exports.options = function() return Settings.all(mod.save) end
  exports.setOption = function(key, value) Settings.set(mod.save, key, value) end
end

return function(mod)
  local app = newApp(mod)
  installOptions(app)
  installTradeEvos(app)
  installEvoShop(app)
  installShiny(app)
  installLegends(app)
  installWild(app)
  installNationalDex(app)
  mod.exports = mod.exports or {}
  exportAll(mod.exports, app)
end
