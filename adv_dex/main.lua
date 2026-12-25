-- Advance Dex: the whole Pokedex in one save, without trades, for the Gen 3
-- games (docs/dev/dex-plan.md).
--
--   * the options (src/Options.lua) on the ADVANCE DEX page of the game's
--     OPTIONS screen (src/shared/OptionsPage.lua), their values kept per save
--     in the mod's save bucket (src/shared/Settings.lua);
--   * DEX STYLE: the new Pokedex, its list on the cover and an entry with
--     where to find each Pokemon and how it evolves (src/dex/); its other
--     models are key items the gym leaders give (src/dex/Models.lua).
--
-- It is being split into five mods (docs/dev/split-plan.md): the new
-- Pokedex is the last part still here, and this mod asks for the other four.
--
-- Other mods read the options through
-- `mod.find("adv_dex").exports.option(key)`.

local MODULES = {
  "shared.Engine", "shared.Settings", "shared.OptionsPage", "shared.Areas", "shared.Icons", "shared.Paint",
  "shared.Places", "shared.Screens", "shared.ScriptRows", "shared.Story", "shared.Ways", "shared.WildLink",
  "Options", "ItemArt",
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
  local refused = Models.register(app.mod.content, look)
  for _, id in ipairs(refused) do print("[adv_dex] item refused: " .. id) end
  for _, row in ipairs(Models.ROWS) do numbers[row.number] = row.item end
  app.m.ItemArt.install(parts, numbers)
  local env = Story.new(parts)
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
  local screens, Places = app.m["shared.Screens"].new(parts, app.m["shared.Paint"]), app.m["shared.Places"]
  return {
    m = app.m, option = app.option, evos = function() return app.find("adv_evos") end,
    screens = screens,
    wild = app.wild, mapId = app.models.mapId,
    maps = function() return parts.Runtime._game.data.maps end,
    wildTable = function(id) return Places.wildTable(parts, id) end,
    placeName = function(id, def) return Places.name(parts, id, def) end,
    news = function() return app.m["dex.Models"].news(app.models) end,
    national = function()
      local session = parts.Runtime.getSession()
      return app.wild.mode() == "national" or parts.PokedexData.isNationalUnlocked(session, session.dex)
    end,
  }
end

-- The new Pokedex.  After installModels, which it asks.
local function installPokedex(app)
  local parts = app.engine.parts(app.m["shared.Screens"].PARTS, app.m["shared.Places"].PARTS, {
    Breeding = "core.game3.breeding",
    HoennDex = "ui.game3.rse.pokedex",
    Items = "core.game3.items_data",
    KantoDex = "ui.game3.pokedex",
    PokedexData = "core.game3.pokedex_data",
    Space = "core.game3.scripting.space",
  })
  if not (parts and app.models) then return end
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
  installModels(app)
  installPokedex(app)
  mod.exports = mod.exports or {}
  exportAll(mod.exports, app)
end
