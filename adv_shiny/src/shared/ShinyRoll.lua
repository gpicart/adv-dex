-- An extra shiny roll for a Pokemon made for the player.
--
-- In Gen 3 a Pokemon is shiny when its personality value fits the trainer's
-- ID.  So a roll that hits looks for a personality that does, and that gives
-- the same nature, gender, ability and Unown letter as the one the game drew.
-- The Pokemon is then truly shiny: in the PC, in a link and without the mod.
local ShinyRoll = {}

local WORD = 65536
local xor = bit.bxor

-- pokefirered/src/pokemon.c:6062 IsShinyOtIdPersonality.  `key` is the
-- trainer's two ID halves, one xor the other.
function ShinyRoll.isShiny(personality, key)
  return xor(key, xor(math.floor(personality / WORD), personality % WORD)) < 8
end

-- The nearest shiny personality `same` accepts, going up from the game's own
-- lower half; the game's own when there is none.
function ShinyRoll.find(personality, key, same)
  if ShinyRoll.isShiny(personality, key) then return personality end
  local low = personality % WORD
  for step = 0, WORD - 1 do
    local half = (low + step) % WORD
    local upper = xor(key, half)
    upper = upper - upper % 8
    for last = 0, 7 do
      local candidate = (upper + last) * WORD + half
      if same(candidate) then return candidate end
    end
  end
  return personality
end

-- Whether the extra roll hits.  `odds` is the option's value: "game" or the
-- one in how many.
function ShinyRoll.hits(odds, random)
  local n = tonumber(odds)
  return n ~= nil and random() % n == 0
end

-- The same with `extra` more rolls, each at the game's odds and at SHINY
-- ODDS': the DexNav's chain gives them (adv_dexnav/src/Chain.lua).
function ShinyRoll.hitsWith(odds, random, extra)
  for _ = 1, extra or 0 do
    if random() < 8 or ShinyRoll.hits(odds, random) then return true end
  end
  return ShinyRoll.hits(odds, random)
end

-- What makes Pokemon shiny.  `engine`: its modules Pokemon, Rng and Runtime;
-- `odds()`: SHINY ODDS' value.
function ShinyRoll.maker(engine, odds)
  local Pokemon, Rng = engine.Pokemon, engine.Rng
  local maker = {}

  local function keyOf(session)
    local id = tonumber(session.trainerId or session.id or session.playerId) or 0
    return xor(id % WORD, Pokemon.playerSecretId(session) % WORD)
  end

  -- A shiny stand-in for `personality`, nil when the roll misses (and the
  -- `extra` ones with it).  `sure`: no roll, it is one.
  function maker.roll(session, species, personality, extra, sure)
    if not (session and (sure or ShinyRoll.hitsWith(odds(), Rng.Random, extra))) then return nil end
    local p = (tonumber(personality) or Rng.Random32()) % (WORD * WORD)
    local nature, gender = Pokemon.natureId(p), Pokemon.gender(species, p)
    local look, key = Pokemon.picSpecies(species, p), keyOf(session)
    local function looksTheSame(q)
      return Pokemon.gender(species, q) == gender and Pokemon.picSpecies(species, q) == look
    end
    local found = ShinyRoll.find(p, key, function(q)
      return q % 2 == p % 2 and Pokemon.natureId(q) == nature and looksTheSame(q)
    end)
    if ShinyRoll.isShiny(found, key) then return found end
    -- For one trainer in about a thousand, some Unown letters have no shiny
    -- of some natures: the letter stays.
    return ShinyRoll.find(p, key, looksTheSame)
  end

  function maker.session() return engine.Runtime.getSession() end
  return maker
end

return ShinyRoll
