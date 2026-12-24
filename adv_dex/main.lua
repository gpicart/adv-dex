-- Advance Dex: the whole Pokedex in one save, without trades, for the Gen 3
-- games (docs/dev/dex-plan.md).
--
--   * the options on an ADVANCE DEX page of the game's OPTIONS screen
--     (src/OptionsPage.lua), their values kept per save in the mod's save
--     bucket (src/Settings.lua);
--   * TRADE EVOS: trade evolutions by level or with the item, no trade
--     (src/TradeEvos.lua).
--
-- Other mods read the options through
-- `mod.find("adv_dex").exports.option(key)`.

local MODULES = { "Settings", "OptionsPage", "TradeEvos" }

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
  local parts = {
    Evolution = engine("core.game3.evolution"),
    Items = engine("core.game3.items_data"),
    Pokemon = engine("core.game3.pokemon"),
    Profile = engine("core.game3.profile"),
  }
  if not (parts.Evolution and parts.Items and parts.Pokemon and parts.Profile) then return end
  app.m.TradeEvos.install(parts, function() return app.option("tradeEvos") == "on" end)
end

local function exportOptions(exports, app)
  local mod, Settings = app.mod, app.m.Settings
  exports.Settings = Settings
  exports.option = app.option
  exports.options = function() return Settings.all(mod.save) end
  exports.setOption = function(key, value) Settings.set(mod.save, key, value) end
end

return function(mod)
  local app = newApp(mod)
  installOptions(app)
  installTradeEvos(app)
  mod.exports = mod.exports or {}
  exportOptions(mod.exports, app)
end
