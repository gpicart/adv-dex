-- Advance Evolutions: TRADE EVOS, the evolutions that ask for a trade without
-- one (src/TradeEvos.lua), and what they need on sale (src/EvoShop.lua), for
-- the Gen 3 games.  One of the mods of the Advance Dex pack
-- (docs/dev/split-plan.md); it needs none of the others.
--
-- Its option is on the ADVANCE DEX page of OPTIONS.  Other mods read it
-- through `mod.find("adv_evos").exports.option("tradeEvos")`, and the level of
-- the evolutions by trade alone as `exports.LEVEL`.

return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Engine = require(src .. "shared.Engine")
  local TradeEvos, EvoShop = require(src .. "TradeEvos"), require(src .. "EvoShop")
  local Settings = require(src .. "shared.Settings").new(require(src .. "Options"))
  local function on() return Settings.get(mod.save, "tradeEvos") == "on" end

  require(src .. "shared.OptionsPage").add(mod, Engine.module("ui.game3.option_rows"), Settings)
  local Regions = require(src .. "shared.Regions")
  local parts = Engine.parts({
    Evolution = "core.game3.evolution",
    Items = "core.game3.items_data",
    Map = "core.game3.map",
    Marts = "core.game3.marts",
    Pokemon = "core.game3.pokemon",
    Profile = "core.game3.profile",
  })
  if parts then
    TradeEvos.install(parts, on)
    mod.content.items:patch("MOON_STONE", EvoShop.MOON_STONE)
    parts.regions = Regions.forMod(mod, Engine)
    function parts.hasStoneClerk(id)
      local sea = mod.find("adv_across_the_sea")
      return sea ~= nil and sea.exports.hasStoneClerk ~= nil and sea.exports.hasStoneClerk(id)
    end
    EvoShop.install(parts, on)
  end

  mod.exports = mod.exports or {}
  Settings.export(mod.exports, mod.save)
  mod.exports.LEVEL = TradeEvos.LEVEL
  -- For the debug menu.
  mod.exports.tests = { evoItems = EvoShop.ITEMS }
end
