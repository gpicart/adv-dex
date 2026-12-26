-- With WILD on NATIONAL every species is around from the start, so the
-- National Pokedex is too: its screens, the number on a Pokemon's summary,
-- and FireRed and LeafGreen's stop to evolutions past 151 and to writing down
-- the ones met and caught past it.
--
-- The game's own flag is never set, because the story reads it.  Instead the
-- engine's two readers answer yes only while one of those is asking;
-- everybody else, scripts and other mods included, gets the real answer.
local NationalDex = {}

-- The functions that ask, by engine part.
local ASKING = {
  Dex = { "registerEncounter", "registerCapture" },
  HoennDex = { "show", "showCaughtMon" },
  KantoDex = { "show", "showRegistration", "handleInput", "draw" },
  Summary = { "dexNumber" },
  RubySummary = { "draw" },
}

-- Answers yes for the game while `asking.depth` is not 0.
local function wrapReader(module, name, asking, enabled)
  local read = module[name]
  module[name] = function(...)
    if asking.depth > 0 and enabled() then return true end
    return read(...)
  end
end

local function wrapAsking(module, name, asking)
  local run = module[name]
  module[name] = function(...)
    asking.depth = asking.depth + 1
    local result = { pcall(run, ...) }
    asking.depth = asking.depth - 1
    if not result[1] then error(result[2], 0) end
    return unpack(result, 2, table.maxn(result))
  end
end

-- `engine`: Dex, PokedexData, Evolution and the ones of ASKING.
function NationalDex.install(engine, enabled)
  local asking = { depth = 0 }
  wrapReader(engine.Dex, "nationalEnabled", asking, enabled)
  wrapReader(engine.PokedexData, "isNationalUnlocked", asking, enabled)
  for part, names in pairs(ASKING) do
    for _, name in ipairs(names) do wrapAsking(engine[part], name, asking) end
  end
  local allows = engine.Evolution.nationalAllows
  function engine.Evolution.nationalAllows(...)
    return enabled() or allows(...)
  end
end

return NationalDex
