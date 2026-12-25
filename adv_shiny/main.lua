-- Advance Shiny: SHINY ODDS, an extra shiny roll wherever a Pokemon is made
-- for the player (src/Shiny.lua), for the Gen 3 games.  One of the mods of
-- the Advance Dex pack (docs/dev/split-plan.md); it needs none of the others.
--
-- Its option is on the ADVANCE DEX page of OPTIONS.  Other mods read it
-- through `mod.find("adv_shiny").exports.option("shinyOdds")`, and one that
-- sets `encounter.shinyRolls` before a wild battle gets that many more rolls.

return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Engine, Shiny = require(src .. "shared.Engine"), require(src .. "Shiny")
  local Settings = require(src .. "shared.Settings").new(require(src .. "Options"))
  -- `force.shiny`: the next wild Pokemon is shiny, once.  For the debug menu.
  local force = {}

  require(src .. "shared.OptionsPage").add(mod, Engine.module("ui.game3.option_rows"), Settings)
  local parts = Engine.parts({
    Bridge = "core.game3.battle_bridge",
    Breeding = "core.game3.breeding",
    Party = "core.game3.party",
    Pokemon = "core.game3.pokemon",
    Rng = "core.game3.rng",
    Roamer = "core.game3.roamer",
    Runtime = "core.game3.runtime",
  })
  if parts then
    local function odds() return Settings.get(mod.save, "shinyOdds") end
    Shiny.install(parts, require(src .. "shared.ShinyRoll").maker(parts, odds), force)
  end

  mod.exports = mod.exports or {}
  Settings.export(mod.exports, mod.save)
  mod.exports.tests = { shiny = force }
end
