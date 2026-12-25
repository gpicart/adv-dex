-- Advance Dex: the whole Pokedex in one save, without trades, for the Gen 3
-- games (docs/dev/dex-plan.md).
--
--   * the options (src/Options.lua) on the ADVANCE DEX page of the game's
--     OPTIONS screen (src/shared/OptionsPage.lua), their values kept per save
--     in the mod's save bucket (src/shared/Settings.lua);
--   * DEXNAV: the map's wild Pokemon, from the START menu, Hoenn's PokeNav
--     or SELECT, a call to battle one of them, and the chain of the same
--     species (src/nav/);
--   * DEX STYLE: the new Pokedex, its list on the cover and an entry with
--     where to find each Pokemon and how it evolves (src/dex/); its other
--     models are key items the gym leaders give (src/dex/Models.lua).
--
-- It is being split into five mods (docs/dev/split-plan.md): Advance Wild,
-- Advance Shiny and Advance Evolutions are already on their own, and this one
-- asks for them.
--
-- Other mods read the options through
-- `mod.find("adv_dex").exports.option(key)`.

local MODULES = {
  "shared.Engine", "shared.Settings", "shared.OptionsPage", "shared.Areas", "shared.ScriptRows", "shared.Story",
  "shared.WildLink", "Options", "ItemArt",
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

-- What the steps below share: `mod`, the modules `m`, `option(key)`,
-- `find(id)` and `wild`, what Advance Wild answers.
local function newApp(mod)
  local m = loadModules(mod.path:gsub("[/\\]", ".") .. ".src.")
  local app = { mod = mod, m = m, engine = m["shared.Engine"] }
  m.Settings = m["shared.Settings"].new(m.Options)
  function app.option(key) return m.Settings.get(mod.save, key) end
  -- What another mod of the pack exports, nil when it is not there.
  function app.find(id)
    local other = mod.find(id)
    return other and other.exports
  end
  app.wild = m["shared.WildLink"].new(function() return app.find("adv_wild") end)
  return app
end

-- The mod's rows of the ADVANCE DEX page.
local function installOptions(app)
  local m = app.m
  m["shared.OptionsPage"].add(app.mod, app.engine.module("ui.game3.option_rows"), m.Settings, function(key, value)
    return key ~= "dexStyle" or not app.models or m["dex.Models"].owns(app.models, value)
  end)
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
    local land = m["nav.Ways"].landOf(def and tonumber(def.mapType))
    return m["nav.Ways"].of(header, app.wild.guests(header), m["shared.Areas"], app.wild.guestOdds(), land,
      app.wild.marker(parts.Map.current, true))
  end
  env.hour = app.wild.hour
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

-- The chain of the same species.  Advance Shiny loads before this mod: it makes
-- the rolls the chain adds.
local function installChain(app)
  local parts = app.engine.parts({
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
  local parts = app.engine.parts({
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
  app.dexNav.env.select = app.m["nav.Select"].install(parts, app.mod.save, on, app.dexNav.open)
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
  app.m["nav.PokeNav"].installEmerald(parts, on, app.dexNav.open)
  app.m["nav.PokeNav"].installRuby(parts, on, app.dexNav.open)
end

-- The Pokedex's other models: their items, their pictures and the professor
-- who gives them.
local function installModels(app)
  local parts = app.engine.parts({
    Bag = "core.game3.bag",
    HoennBag = "ui.game3.rse.bag_chrome",
    Items = "core.game3.items_data",
    KantoBag = "ui.game3.bag_chrome",
  })
  local story = app.engine.parts(app.m["shared.Story"].PARTS)
  if not (parts and story) then return end
  local Models, numbers = app.m["dex.Models"], {}
  local function look(value)
    if value then app.m.Settings.set(app.mod.save, "dexStyle", value) end
    return app.option("dexStyle")
  end
  local refused = Models.register(app.mod.content, look)
  for _, id in ipairs(refused) do print("[adv_dex] item refused: " .. id) end
  for _, row in ipairs(Models.ROWS) do numbers[row.number] = row.item end
  app.m.ItemArt.install(parts, numbers)
  local env = app.m["shared.Story"].new(story)
  env.save = app.mod.save
  function env.has(number)
    local session = env.session()
    return session ~= nil and session.bag ~= nil and parts.Bag.has(session.bag, number, 1)
  end
  function env.put(number, on) parts.Bag.set(env.session().bag, number, on and 1 or 0) end
  Models.install(app.m["shared.ScriptRows"], env, app.mod.events)
  app.models, app.look = env, look
end

-- What the new Pokedex takes from the other steps (src/dex/Game.lua).
local function pokedexOwn(app, parts)
  local nav = app.dexNav.env
  return {
    m = app.m, option = app.option, evos = function() return app.find("adv_evos") end,
    ui = nav.ui, state = nav.state, sound = nav.sound, open = nav.open, close = nav.close,
    wild = app.wild, mapId = app.models.mapId,
    maps = function() return parts.Runtime._game.data.maps end,
    wildTable = function(id) return wildTable(parts, id) end,
    placeName = function(id, def) return placeName(parts, id, def) end,
    news = function() return app.m["dex.Models"].news(app.models) end,
    national = function()
      local session = parts.Runtime.getSession()
      return app.wild.mode() == "national" or parts.PokedexData.isNationalUnlocked(session, session.dex)
    end,
  }
end

-- The new Pokedex.  After installDexNav and installModels, which it asks.
local function installPokedex(app)
  local parts = app.engine.parts({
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
  if not (parts and app.dexNav and app.models) then return end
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
  app.m.Settings.export(exports, app.mod.save)
  -- How to get a species in this save, as the WHERE tab says it.
  exports.where = function(species) return app.pokedex and app.pokedex.where(species) or {} end
  -- For the debug menu and tests, nothing a player needs.
  exports.tests = app.m.Tests.new(app)
end

return function(mod)
  local app = newApp(mod)
  installOptions(app)
  installChain(app)
  installDexNav(app)
  installSelect(app)
  installPokeNav(app)
  installModels(app)
  installPokedex(app)
  mod.exports = mod.exports or {}
  exportAll(mod.exports, app)
end
