-- The chain's shiny rolls (`encounter.shinyRolls`, Chain.lua) when Advance
-- Shiny is not there to make them, at the game's own odds.
local ChainShiny = {}

-- What makes `rolls` rolls for a wild `encounter`.  `maker`: ShinyRoll.maker's.
function ChainShiny.roll(maker)
  return function(encounter, rolls)
    local species = encounter.species or encounter.id
    local shiny = maker.roll(maker.session(), species, encounter.personality, rolls)
    encounter.personality = shiny or encounter.personality
  end
end

-- `Bridge`: the engine's battle_bridge; `roll`: ChainShiny.roll's;
-- `alone()`: whether Advance Shiny is missing; `rolled(opts)`: whether a
-- battle's Pokemon had its rolls on the map (src/shared/SeenWild.lua).
function ChainShiny.install(Bridge, roll, alone, rolled)
  local startWild = Bridge.startWild
  function Bridge.startWild(mod, game, encounter, opts)
    local rolls = type(encounter) == "table" and encounter.shinyRolls or 0
    if rolls > 0 and alone() and not rolled(opts) then roll(encounter, rolls) end
    return startWild(mod, game, encounter, opts)
  end
end

return ChainShiny
