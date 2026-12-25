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
--   * TIME OF DAY: which of them come out by day and by night (src/Hours.lua,
--     src/HourTables.lua), by Advance Day's clock or Hoenn's;
--   * the evolution items at the department store (src/EvoShop.lua);
--   * the legendaries (src/legends/): on the map (src/Legends.lua,
--     src/LegendArt.lua), the event islands' tickets (src/Tickets.lua), and
--     Kanto's three beasts, one after the other (src/Beasts.lua);
--   * DEXNAV: the map's wild Pokemon, from the START menu, Hoenn's PokeNav
--     or SELECT, a call to battle one of them, and the chain of the same
--     species (src/nav/);
--   * DEX STYLE: the new Pokedex, its list on the cover and an entry with
--     where to find each Pokemon and how it evolves (src/dex/); its other
--     models are key items the gym leaders give (src/dex/Models.lua).
--
-- Other mods read the options through
-- `mod.find("adv_dex").exports.option(key)`.

local MODULES = {
  "Settings", "OptionsPage", "TradeEvos", "Shiny", "Guests", "guests.Hoenn", "guests.Kanto",
  "national.Hoenn", "national.Kanto", "Wild", "Hours", "HourTables", "DexAreas", "NationalDex", "EvoShop",
  "legends.Hoenn", "legends.Kanto", "LegendArt", "Legends", "ScriptRows", "Tickets", "Beasts", "ItemArt",
  "nav.Ways", "nav.Cursor", "nav.Icons", "nav.Paint", "nav.AreaView", "nav.CardView", "nav.DexNav",
  "nav.Call", "nav.Field", "nav.Chain", "nav.PokeNav",
  "nav.Select",
  "dex.Scripted", "dex.Where", "dex.Family", "dex.Facts", "dex.Marks", "dex.Device", "dex.Pages",
  "dex.StatsPage", "dex.Entry", "dex.Roster", "dex.Cover", "dex.Swipe",
  "dex.Notebook", "dex.NotebookPages", "dex.NotebookList", "dex.Dark", "dex.DarkPages", "dex.DarkList",
  "dex.Skins", "dex.Models",
  "dex.Pokedex", "dex.Game", "dex.Native",
  "Tests",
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

-- What the steps below share: `mod`, the modules `m`, `option(key)` and
-- `force`, what a test asks for (src/Tests.lua).
local function newApp(mod)
  local m = loadModules(mod.path:gsub("[/\\]", ".") .. ".src.")
  local app = { mod = mod, m = m, force = {} }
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
    return m.OptionsPage.append(rows, m.Settings, mod.save, function(key, value)
      return key ~= "dexStyle" or not app.models or m["dex.Models"].owns(app.models, value)
    end, function(key)
      if key == "timeOfDay" and app.option(key) == "on" and not app.hasClock() then return "NO CLOCK" end
    end)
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
  if parts then app.m.Shiny.install(parts, function() return app.option("shinyOdds") end, app.force) end
end

-- What the legendaries' steps ask the engine for (src/Legends.lua,
-- src/Tickets.lua and src/Beasts.lua say what each entry is).
local function legendsEnv(app, parts)
  local Space, Flags, Profile = parts.Space, parts.Flags, parts.Profile
  local env = { Objects = parts.Objects, save = app.mod.save, ScriptRows = app.m.ScriptRows, called = {} }
  local PREFIX = { emerald = "EM_", ruby = "RU_", sapphire = "SA_", firered = "FR_", leafgreen = "FR_" }
  local function idOf(name) return parts.Pokemon.speciesFromName(name) end
  function env.bundle() return Space.bundle end
  -- One Island's maps have a prefix of their own.
  function env.mapId(name)
    return name:find("^SEVII_") and name or (PREFIX[Profile.active().id] or "") .. name
  end
  function env.session() return parts.Runtime.getSession() end
  env.species, env.graphicsId = idOf, app.m.LegendArt.graphicsId
  function env.flagId(flag) return tonumber(flag) or Flags.active().IDS[flag] end
  function env.getFlag(id) return Flags.getFlag(Space.getStore(), nil, id) end
  function env.clearFlag(id) Flags.setFlag(Space.getStore(), nil, id, false) end
  function env.caught(name) return parts.Dex.isCaught(parts.Runtime.getSession().dex, idOf(name)) end
  function env.toText(ascii) return parts.TextIR.fromAscii(ascii) end
  function env.state()
    return { game = Profile.active().id, family = Profile.active().family, wild = app.option("wild"),
      badges = Flags.countBadges(Space.getStore()), league = env.getFlag(env.flagId("FLAG_SYS_GAME_CLEAR")) }
  end
  return env
end

-- The legendaries on the map, the event islands' tickets and the beasts.
-- A region's maps are not in the other's games, so both can be installed.
local function installLegends(app)
  local parts = engineParts({
    Dex = "core.game3.dex",
    Flags = "core.game3.scripting.flags",
    Objects = "core.game3.objects",
    OwSprites = "core.game3.ow_sprites",
    Pokemon = "core.game3.pokemon",
    Profile = "core.game3.profile",
    Roamer = "core.game3.roamer",
    Runtime = "core.game3.runtime",
    Space = "core.game3.scripting.space",
    TextIR = "core.game3.scripting.text_ir",
  })
  if not parts then return end
  local m, env, events = app.m, legendsEnv(app, parts), app.mod.events
  local Hoenn, Kanto = m["legends.Hoenn"], m["legends.Kanto"]
  m.LegendArt.install(parts, function() return love and love.timer and love.timer.getTime() or 0 end)
  for _, region in ipairs({ Hoenn, Kanto }) do
    m.Legends.install(env, events, region.SPOTS)
    m.Tickets.install(env, events, region)
  end
  m.Beasts.install(env, events, parts.Roamer)
  app.legendsEnv = env
  function app.spots() return (parts.Profile.active().family == "rse" and Hoenn or Kanto).SPOTS end
  function app.legends() return m.Legends.spots(app.spots(), env.state()), env.mapId end
end

-- The clock of TIME OF DAY: Advance Day's; without it Hoenn's own, with the
-- same hours of night.  FireRed and LeafGreen have none.
local function installClock(app)
  local parts = engineParts({
    Profile = "core.game3.profile", Rtc = "core.game3.rtc", Runtime = "core.game3.runtime",
  })
  local function advDay()
    local other = app.mod.find("adv_day")
    return other and other.exports and other.exports.isNight and other.exports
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
    return def ~= nil and OPEN_SKY[tonumber(def.mapType)] == true
  end
  function env.random(n) return parts.Rng.Random() % n end
  return env
end

-- The guests in the wild, and them and the legendaries in the Pokedex.
local function installWild(app)
  local parts = engineParts({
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
  local function mode() return app.option("wild") end
  local function enabled() return mode() ~= "game" end
  app.hours = app.m.HourTables.new(app.m, hoursEnv(app, parts))
  app.atlas = app.m.Wild.install(app.m, parts, mode, app.force, app.hours)
  app.m.DexAreas.installHoenn(parts, app.atlas, enabled, app.legends)
  app.m.DexAreas.installKanto(parts, app.atlas, enabled, app.legends)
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

-- A map's name as the game writes it, without the floor.
local function placeName(parts, map, def)
  local section = def and def.regionMapSectionId
  if parts.Profile.active().family == "rse" then return parts.Mapsec.name(section) end
  return parts.Sections.getPlaceName(map, section)
end

-- The encounter table of map `id`, nil without one of its own: the engine
-- answers a route's house with the route's.
local function wildTable(parts, id)
  local header = parts.Encounters.tableFor(id)
  if not (header and header.mapNum) then return header end
  local group, num = parts.Catalog.groupNumFor(id)
  return group == header.mapGroup and num == header.mapNum and header or nil
end

-- What the DexNav asks the engine for (src/nav/DexNav.lua).
local function dexNavEnv(app, parts)
  local m, env = app.m, { Pokemon = parts.Pokemon }
  env.ui = m["nav.Paint"].new(parts.Font, parts.Pokemon, function()
    local id = parts.Profile.active().id
    return id == "ruby" or id == "sapphire"
  end)
  function env.ways()
    local header, def = wildTable(parts, parts.Map.current), parts.Map.currentDef()
    local guests = app.option("wild") ~= "game" and app.atlas and app.atlas.of(header) or nil
    local land, mark = m["nav.Ways"].landOf(def and tonumber(def.mapType)), app.hours.marker(parts.Map.current, true)
    return m["nav.Ways"].of(header, guests, m.Guests.AREAS, m.Wild.GUEST_ODDS, land, mark)
  end
  env.hour = app.hours.hour
  function env.title() return placeName(parts, parts.Map.current, parts.Map.currentDef()) end
  function env.state(species)
    local dex = parts.Runtime.getSession().dex
    return parts.Dex.isCaught(dex, species) and "caught" or parts.Dex.isSeen(dex, species) and "seen" or "unseen"
  end
  function env.sound(name) parts.Audio.playSe(parts.Sounds.resolve(name)) end
  function env.open(layer, screen)
    parts.Stack.push(layer, screen, { hideBelow = true, fullscreen = true })
  end
  env.close = parts.Stack.pop
  -- Until installSelect.
  env.select = { get = function() return false end, toggle = function() end }
  function env.random(n) return parts.Rng.Random() % n end
  function env.calls() return app.option("dexnavCall") == "on" end
  function env.around() return m["nav.Field"].around(parts, m["nav.Call"].RODS) end
  function env.fight(layer, encounter) return m["nav.Field"].fight(parts, layer, encounter) end
  function env.chain(species) return app.chain and app.option("dexnavChain") == "on" and app.chain.count(species) end
  return env
end

-- The chain of the same species.  After installShiny, whose rolls it feeds.
local function installChain(app)
  local parts = engineParts({
    Breeding = "core.game3.breeding",
    Bridge = "core.game3.battle_bridge",
    Map = "core.game3.map",
    Pokemon = "core.game3.pokemon",
    Rng = "core.game3.rng",
  })
  if not parts then return end
  local Pokemon, env = parts.Pokemon, {}
  function env.on() return app.option("dexnavChain") == "on" end
  function env.map() return parts.Map.current end
  function env.random(n) return parts.Rng.Random() % n end
  function env.moves(species, level) return (Pokemon.movesAtLevel(species, level)) or {} end
  -- Only the first of a family has the list.
  function env.eggMoves(species) return Pokemon.eggMoves(parts.Breeding.eggSpecies(species)) end
  app.chain = app.m["nav.Chain"].install(parts.Bridge, app.mod.events, app.mod.save, env)
end

-- The DexNav and its row in the START menu.
local function installDexNav(app)
  local parts = engineParts({
    Audio = "core.game3.audio",
    Bag = "core.game3.bag",
    Bridge = "core.game3.battle_bridge",
    Catalog = "import.gba.map_catalog",
    Dex = "core.game3.dex",
    Encounters = "core.game3.encounters",
    FieldMoves = "core.game3.field_moves",
    Font = "ui.game3.frlg_font",
    ItemUse = "core.game3.item_use",
    Map = "core.game3.map",
    Mapsec = "ui.game3.rse.mapsec",
    Objects = "core.game3.objects",
    Player = "core.game3.player",
    Pokemon = "core.game3.pokemon",
    Profile = "core.game3.profile",
    Rng = "core.game3.rng",
    Runtime = "core.game3.runtime",
    Sections = "import.gba.map_sections_extract",
    Sounds = "core.game3.se_ids",
    Space = "core.game3.scripting.space",
    Stack = "ui.game3.stack",
    StartMenu = "ui.game3.start_menu",
    EmeraldNav = "ui.game3.rse.pokenav.init",
    RubyNav = "ui.game3.rs.pokenav.init",
  })
  if not parts then return end
  local function on() return app.option("dexnav") == "on" end
  local env = dexNavEnv(app, parts)
  app.dexNav = { env = env, open = app.m["nav.DexNav"].install(app.m, env, app.mod.hooks, on) }
end

-- The DexNav on SELECT.  After installDexNav, whose screens assign it.
local function installSelect(app)
  local parts = engineParts({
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
  app.dexNav.env.select = app.m["nav.Select"].install(parts, app.mod.save, on, app.dexNav.open)
end

-- The DexNav in Hoenn's PokeNav.  After installDexNav, which says how to
-- open it.
local function installPokeNav(app)
  local parts = engineParts({
    EmeraldGfx = "ui.game3.rse.pokenav.gfx",
    Font = "ui.game3.frlg_font",
    MainMenu = "ui.game3.rse.pokenav.main_menu",
    RubyGfx = "ui.game3.rs.pokenav.gfx",
    RubyNav = "ui.game3.rs.pokenav.init",
  })
  if not (parts and app.dexNav) then return end
  local function on() return app.option("dexnav") == "on" end
  app.m["nav.PokeNav"].installEmerald(parts, on, app.dexNav.open)
  app.m["nav.PokeNav"].installRuby(parts, on, app.dexNav.open)
end

-- The Pokedex's other models: their items, their pictures and the professor
-- who gives them.  After installLegends, whose env it shares.
local function installModels(app)
  local parts = engineParts({
    Bag = "core.game3.bag",
    HoennBag = "ui.game3.rse.bag_chrome",
    Items = "core.game3.items_data",
    KantoBag = "ui.game3.bag_chrome",
  })
  if not (parts and app.legendsEnv) then return end
  local Models, numbers = app.m["dex.Models"], {}
  local function look(value)
    if value then app.m.Settings.set(app.mod.save, "dexStyle", value) end
    return app.option("dexStyle")
  end
  local refused = Models.register(app.mod.content, look)
  for _, id in ipairs(refused) do print("[adv_dex] item refused: " .. id) end
  for _, row in ipairs(Models.ROWS) do numbers[row.number] = row.item end
  app.m.ItemArt.install(parts, numbers)
  local env = setmetatable({}, { __index = app.legendsEnv })
  function env.has(number)
    local session = env.session()
    return session ~= nil and session.bag ~= nil and parts.Bag.has(session.bag, number, 1)
  end
  function env.put(number, on) parts.Bag.set(env.session().bag, number, on and 1 or 0) end
  Models.install(app.m.ScriptRows, env, app.mod.events)
  app.models, app.look = env, look
end

-- What the new Pokedex takes from the other steps (src/dex/Game.lua).
local function pokedexOwn(app, parts)
  local nav = app.dexNav.env
  return {
    m = app.m, option = app.option, ui = nav.ui, state = nav.state, sound = nav.sound, open = nav.open,
    close = nav.close, legends = function() return (app.legends()) end,
    mapId = function(name) return select(2, app.legends())(name) end,
    maps = function() return parts.Runtime._game.data.maps end,
    guests = function(header) return app.option("wild") ~= "game" and app.atlas and app.atlas.of(header) or nil end,
    mark = app.hours.marker,
    byHour = function() return app.hours.hour() ~= nil end,
    wildTable = function(id) return wildTable(parts, id) end,
    placeName = function(id, def) return placeName(parts, id, def) end,
    news = function() return app.models and app.m["dex.Models"].news(app.models) end,
    national = function()
      local session = parts.Runtime.getSession()
      return app.option("wild") == "national" or parts.PokedexData.isNationalUnlocked(session, session.dex)
    end,
  }
end

-- The new Pokedex.  After installDexNav and installLegends, which it asks.
local function installPokedex(app)
  local parts = engineParts({
    Audio = "core.game3.audio",
    Breeding = "core.game3.breeding",
    Catalog = "import.gba.map_catalog",
    Dex = "core.game3.dex",
    Encounters = "core.game3.encounters",
    HoennDex = "ui.game3.rse.pokedex",
    Items = "core.game3.items_data",
    KantoDex = "ui.game3.pokedex",
    Mapsec = "ui.game3.rse.mapsec",
    PokedexData = "core.game3.pokedex_data",
    Pokemon = "core.game3.pokemon",
    Profile = "core.game3.profile",
    Runtime = "core.game3.runtime",
    Sections = "import.gba.map_sections_extract",
    Space = "core.game3.scripting.space",
  })
  if not (parts and app.dexNav and app.legends) then return end
  local env = app.m["dex.Game"].new(parts, pokedexOwn(app, parts))
  local function on() return app.option("dexStyle") ~= "game" end
  local function open(onClose) app.m["dex.Pokedex"].open(app.m, env, onClose) end
  local ways = { rse = app.m["dex.Native"].installHoenn(parts, on, open),
    frlg = app.m["dex.Native"].installKanto(parts, on, open) }
  function env.original() ways[env.game().family].original() end
  function env.originalEntry(...) ways[env.game().family].entry(...) end
  app.pokedex = env
end

local function exportAll(exports, app)
  local mod, Settings = app.mod, app.m.Settings
  exports.Settings = Settings
  exports.option = app.option
  -- WILD's guests by map number: { land = slots, fishing = slots ... }.
  exports.guests = function() return app.atlas and app.atlas.maps() or {} end
  -- The legendaries' spots of the running game (src/legends/).
  exports.legends = function() return app.legends and (app.legends()) or {} end
  -- How to get a species in this save, as the WHERE tab says it.
  exports.where = function(species) return app.pokedex and app.pokedex.where(species) or {} end
  -- For the debug menu and tests, nothing a player needs.
  exports.tests = app.m.Tests.new(app)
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
  installClock(app)
  installWild(app)
  installNationalDex(app)
  installChain(app)
  installDexNav(app)
  installSelect(app)
  installPokeNav(app)
  installModels(app)
  installPokedex(app)
  mod.exports = mod.exports or {}
  exportAll(mod.exports, app)
end
