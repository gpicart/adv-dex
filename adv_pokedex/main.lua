-- Advance Pokedex: a new Pokedex for the Gen 3 games, that says how to get
-- each Pokemon in this save (docs/dev/dex-plan.md).
--
--   * DEX STYLE: its list on the cover and an entry with where to find each
--     Pokemon and how it evolves (src/dex/); its other models are key items
--     the gym leaders give (src/dex/Models.lua);
--   * the option (src/Options.lua) is on the ADVANCE DEX page of the game's
--     OPTIONS screen (src/shared/OptionsPage.lua), its value kept per save in
--     the mod's save bucket (src/shared/Settings.lua).
--
-- It works alone, and with the other mods of the Advance Dex pack it knows
-- what they add: Advance Wild's Pokemon and Advance Evolutions' rules.
--
-- Other mods read the option through
-- `mod.find("adv_pokedex").exports.option("dexStyle")`.

local MODULES = {
  "shared.Engine", "shared.Settings", "shared.OptionsPage", "shared.Areas", "shared.Icons", "shared.Paint",
  "shared.Places", "shared.Screens", "shared.ScriptRows", "shared.Story", "shared.Ways", "shared.WildLink",
  "shared.MapHours", "shared.Regions",
  "Options", "ItemArt",
  "dex.Books", "dex.Scripted", "dex.Where", "dex.Family", "dex.Facts", "dex.Marks", "dex.Device", "dex.Pages",
  "dex.StatsPage", "dex.Atlas", "dex.Spots", "dex.MapPage", "dex.SizePage", "dex.Ground", "dex.Entry",
  "dex.NewEntry", "dex.Roster", "dex.Filters", "dex.Cover", "dex.Swipe",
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
-- `find(id)`, `wild`, what Advance Wild answers, and `regions`.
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
  app.regions = m["shared.Regions"].forMod(mod, app.engine)
  return app
end

-- The mod's rows of the ADVANCE DEX page.
local function installOptions(app)
  local m = app.m
  m["shared.OptionsPage"].add(app.mod, app.engine.module("ui.game3.option_rows"), m.Settings, function(key, value)
    return key ~= "dexStyle" or not app.models or m["dex.Models"].owns(app.models, value)
  end)
end

-- A region's leaders and professor, who count the badges of all of them.
local function modelsHome(app, env, id)
  local home = app.m["shared.Story"].of(env, app.regions, id)
  local state = home.state
  function home.state()
    local own = state()
    if own then own.badges = env.state().badges end
    return own
  end
  return home
end

-- The Pokedex's other models: their items, their pictures and the professor
-- who gives them.
local function installModels(app)
  local Story = app.m["shared.Story"]
  local parts = app.engine.parts(Story.PARTS, {
    Bag = "core.game3.bag",
    HoennBag = "ui.game3.rse.bag_chrome",
    Items = "core.game3.items_data",
    KantoBag = "ui.game3.bag_chrome",
  })
  if not parts then return end
  local Models, numbers = app.m["dex.Models"], {}
  local function look(value)
    if value then app.m.Settings.set(app.mod.save, "dexStyle", value) end
    return app.option("dexStyle")
  end
  local env = Story.new(parts)
  env.save = app.mod.save
  function env.has(number)
    local session = env.session()
    return session ~= nil and session.bag ~= nil and parts.Bag.has(session.bag, number, 1)
  end
  function env.put(number, on) parts.Bag.set(env.session().bag, number, on and 1 or 0) end
  local refused = Models.register(app.mod.content, env, look)
  for _, id in ipairs(refused) do print("[adv_pokedex] item refused: " .. id) end
  for _, row in ipairs(Models.items()) do numbers[row.number] = row.item end
  app.m.ItemArt.install(parts, numbers)
  app.models, app.look, app.homes = env, look, {}
  for _, id in ipairs({ "hoenn", "kanto" }) do
    app.homes[id] = modelsHome(app, env, id)
    Models.install(app.m["shared.ScriptRows"], app.homes[id], app.mod.events)
  end
end

-- What the Pokedex takes from the other steps (src/dex/Game.lua).
local function pokedexOwn(app, parts)
  local screens, Places = app.m["shared.Screens"].new(parts, app.m["shared.Paint"]), app.m["shared.Places"]
  return {
    m = app.m, option = app.option, evos = function() return app.find("adv_evos") end,
    lineMoves = function() return (app.find("adv_movesets") or {}).lineMoves end,
    screens = screens,
    wild = app.wild, mapHours = app.m["shared.MapHours"].forMod(app.mod), mapId = app.models.mapId,
    -- A mod that joins several regions in one game (src/dex/Books.lua).
    books = function(all)
      local sea = app.find("adv_across_the_sea")
      return sea and sea.pokedexBooks and sea.pokedexBooks(all)
    end,
    pages = function()
      local sea = app.find("adv_across_the_sea")
      return sea and sea.regionMaps and sea.regionMaps()
    end,
    maps = function() return parts.Runtime._game.data.maps end,
    wildTable = function(id) return Places.wildTable(parts, id) end,
    placeName = function(id, def) return Places.name(parts, id, def) end,
    news = function() return app.m["dex.Models"].news(app.homes[app.regions.list()[1].id]) end,
    national = function()
      local session = parts.Runtime.getSession()
      return app.wild.mode() == "national" or parts.PokedexData.isNationalUnlocked(session, session.dex)
    end,
  }
end

-- The new Pokedex.  After installModels, which it asks.
local function installPokedex(app)
  local m = app.m
  local parts = app.engine.parts(m["shared.Screens"].PARTS, m["shared.Places"].PARTS, m["dex.Atlas"].PARTS, {
    Constants = "core.game3.constants",
    KantoChrome = "ui.game3.pokedex_chrome",
    Breeding = "core.game3.breeding",
    HoennDex = "ui.game3.rse.pokedex",
    Items = "core.game3.items_data",
    KantoDex = "ui.game3.pokedex",
    PicCoords = "core.game3.battle.pic_coords",
    PokedexData = "core.game3.pokedex_data",
    Space = "core.game3.scripting.space",
  })
  if not (parts and app.models) then return end
  local env = app.m["dex.Game"].new(parts, pokedexOwn(app, parts))
  app.m["dex.Ground"].install(env.ui, function() return parts.PicCoords.elev end)
  local function on() return app.option("dexStyle") ~= "game" end
  local function open(onClose) app.m["dex.Pokedex"].open(app.m, env, onClose) end
  local function newEntry(species, caught) app.m["dex.NewEntry"].open(app.m, env, species, caught) end
  app.m["dex.Native"].installHoenn(parts, on, open, newEntry)
  app.m["dex.Native"].installKanto(parts, on, open, newEntry)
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
  installModels(app)
  installPokedex(app)
  mod.exports = mod.exports or {}
  exportAll(mod.exports, app)
end
