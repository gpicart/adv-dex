-- Advance Dex: the whole Pokedex in one save, without trades, for the Gen 3
-- games (docs/dev/dex-plan.md).
--
--   * the options on an ADVANCE DEX page of the game's OPTIONS screen
--     (src/OptionsPage.lua), their values kept per save in the mod's save
--     bucket (src/Settings.lua);
--   * TRADE EVOS: trade evolutions by level or with the item, no trade
--     (src/TradeEvos.lua);
--   * SHINY ODDS: an extra shiny roll wherever a Pokemon is made
--     (src/Shiny.lua).
--
-- Other mods read the options through
-- `mod.find("adv_dex").exports.option(key)`.

local MODULES = { "Settings", "OptionsPage", "TradeEvos", "Shiny" }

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
  installShiny(app)
  mod.exports = mod.exports or {}
  exportOptions(mod.exports, app)
end
