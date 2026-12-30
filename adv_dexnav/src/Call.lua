-- The DexNav's call (DEXNAV CALL): A on a card starts a wild battle with
-- that Pokemon, when the player is where it is met.  Pure Lua: what is
-- around the player comes from Field.lua.
local Call = {}

-- The rods' items, the same numbers in the five games.
Call.RODS = { old = 262, good = 263, super = 264 }

-- Why it cannot be called, as the card says it.
Call.REFUSALS = {
  foot = "ONLY ON FOOT", surf = "SURF FIRST", water = "FACE THE WATER", rod = "NEEDS THIS ROD",
  rock = "FACE A ROCK", smash = "NEEDS ROCK SMASH", party = "NOBODY CAN FIGHT",
  hour = "NOT AT THIS HOUR",
}

-- Nil when a call on `way` (its key) works, else a key of REFUSALS.
-- `around` = { canFight, swimming, canFish, rock, smash, rods = { old = .. } }.
function Call.refusal(way, around)
  if not around.canFight then return "party" end
  if way == "water" then return not around.swimming and "surf" or nil end
  if way == "rocks" then return not around.rock and "rock" or not around.smash and "smash" or nil end
  if Call.RODS[way] then return not around.rods[way] and "rod" or not around.canFish and "water" or nil end
  return around.swimming and "foot" or nil
end

-- One of the rolls that give `species` to a row of Scaled.lua, by their
-- weights.
local function pick(rolls, species, random)
  local mine, total = {}, 0
  for _, roll in ipairs(rolls) do
    if roll.species == species then mine[#mine + 1], total = roll, total + roll.weight end
  end
  local left = random(10000) / 10000 * total
  for _, roll in ipairs(mine) do
    left = left - roll.weight
    if left < 0 then return roll end
  end
  return mine[#mine]
end

-- The wild Pokemon of `row`, at one of its levels.  `random(n)` is 0 to n-1.
-- Where WILD SCALING is at work it goes in as the game rolls it, and is
-- raised as the battle starts.
function Call.encounter(row, random)
  if row.rolls then
    local roll = pick(row.rolls, row.lives, random)
    return { species = roll.species, level = roll.level }
  end
  return { species = row.species, level = row.min + random(row.max - row.min + 1) }
end

-- The one it evolved from, that goes up to its level without evolving
-- (Advance Scaling reads `keepSpecies`).
function Call.base(row, random)
  local roll = pick(row.rolls, row.base, random)
  return { species = roll.species, level = roll.level, keepSpecies = true }
end

return Call
