-- The chain's shiny rolls (`encounter.shinyRolls`, Chain.lua) when Advance
-- Shiny is not there to make them, at the game's own odds.
local ChainShiny = {}

-- `Bridge`: the engine's battle_bridge; `maker`: ShinyRoll.maker's;
-- `alone()`: whether Advance Shiny is missing.
function ChainShiny.install(Bridge, maker, alone)
  local startWild = Bridge.startWild
  function Bridge.startWild(mod, game, encounter, opts)
    local rolls = type(encounter) == "table" and encounter.shinyRolls or 0
    if rolls > 0 and alone() then
      local species = encounter.species or encounter.id
      local shiny = maker.roll(maker.session(), species, encounter.personality, rolls)
      encounter.personality = shiny or encounter.personality
    end
    return startWild(mod, game, encounter, opts)
  end
end

return ChainShiny
