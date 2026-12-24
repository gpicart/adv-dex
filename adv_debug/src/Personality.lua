-- A Pokemon's personality value.  In Gen 3 its nature, gender, ability,
-- shininess and Unown letter all come from that one number, so to change one
-- of them the menu looks for another number that gives the same for the rest.
--
-- Pure: `Pokemon` is the engine's module, a `mon` is only read.
local Personality = {}

local WORD = 65536
local xor = bit.bxor
-- Every shiny personality there is for one trainer: each lower half has
-- eight.  About one in 400 fits the rarest wish, one in 1400 an Unown's.
Personality.TRIES = 8 * WORD

-- The trainer's two ID halves, one xor the other.
local function keyOf(mon)
  local full = tonumber(mon.otId) or 0
  local secret = tonumber(mon.otSecretId) or math.floor(full / WORD)
  return xor(full % WORD, secret % WORD)
end

-- What `personality` gives a Pokemon of this species and trainer.
function Personality.traits(Pokemon, mon, personality)
  local p, species = personality or mon.personality or 0, mon.species
  local high, low = math.floor(p / WORD), p % WORD
  return {
    nature = Pokemon.natureId(p), gender = Pokemon.gender(species, p), slot = p % 2,
    shiny = xor(keyOf(mon), xor(high, low)) < 8, look = Pokemon.picSpecies(species, p),
  }
end

-- The upper half that makes `low` shiny, or not.
local function upperFor(key, low, shiny, step)
  local fits = xor(key, low)
  if shiny then return xor(fits, math.floor(step / WORD)) end
  return xor(fits, 8 + step * 40503 % (WORD - 8))
end

-- A personality with `mon`'s traits but for the ones in `wish`, or nil when
-- there is none (a gender the species does not have).
function Personality.find(Pokemon, mon, wish)
  local want, key = Personality.traits(Pokemon, mon), keyOf(mon)
  for name, value in pairs(wish) do want[name] = value end
  local low = (mon.personality or 0) % WORD
  for step = 0, Personality.TRIES - 1 do
    local half = (low + step * 7) % WORD
    local p = upperFor(key, half, want.shiny, step) * WORD + half
    local got, same = Personality.traits(Pokemon, mon, p), true
    for name, value in pairs(want) do same = same and got[name] == value end
    if same then return p end
  end
end

return Personality
