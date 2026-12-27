-- The DexNav's chain (DEXNAV CHAIN): beating or catching the same species
-- again and again on one map makes the next one of it better.
--
--   * any wild battle counts, not only the DexNav's calls: a win or a catch
--     adds one, and with another species a new chain starts at one;
--   * running away, losing or leaving the map ends it;
--   * every step of 5 gives something: from 5, one of the next one's IVs is
--     31; from 10, two; from 15, three; from 20 it knows one of its egg
--     moves.  Each step is also one more shiny roll, up to seven more, at 35
--     (Advance Shiny rolls them, or src/ChainShiny.lua).
--
-- The chain is { species, count, map } in the mod's save bucket.  Roaming
-- Pokemon and the Battle Frontier's are left alone.
local Chain = {}

Chain.MAX_COUNT, Chain.PERFECT = 999, 31
-- The count between two steps, and the most each prize goes up to.
Chain.STEP, Chain.MAX_PERFECT, Chain.MAX_ROLLS = 5, 3, 7
Chain.EGG_MOVE = 20
Chain.IVS = { "hp", "atk", "def", "spe", "spa", "spd" }
-- The card's marks, and the count that lights each.
Chain.MARKS = { { "1 IV", 5 }, { "2 IV", 10 }, { "3 IV", 15 }, { "EGG", Chain.EGG_MOVE } }

local KEY = "chain"
local COUNTS = { win = true, catch = true }

-- What a count gives: { perfect, eggMove, rolls }.
function Chain.bonus(count)
  local steps = math.floor(count / Chain.STEP)
  return { perfect = math.min(Chain.MAX_PERFECT, steps), eggMove = count >= Chain.EGG_MOVE,
    rolls = math.min(Chain.MAX_ROLLS, steps) }
end

-- The chain after a battle with `species` on `map`, nil when it ends.
function Chain.after(chain, species, result, map)
  if not COUNTS[result] then return nil end
  local count = chain and chain.species == species and chain.map == map and chain.count or 0
  return { species = species, count = math.min(Chain.MAX_COUNT, count + 1), map = map }
end

-- Six IVs with `perfect` of them at 31.  `random(n)` is 0 to n-1.
function Chain.ivs(perfect, random)
  local out, left = {}, {}
  for i, name in ipairs(Chain.IVS) do out[name], left[i] = random(Chain.PERFECT + 1), name end
  for _ = 1, perfect do out[table.remove(left, random(#left) + 1)] = Chain.PERFECT end
  return out
end

-- `moves` with one of `eggMoves` it does not know, in the fourth place or
-- the first free one; nil when there is none.
function Chain.withEggMove(moves, eggMoves, random)
  local known, new, out = {}, {}, {}
  for i, move in ipairs(moves) do known[move], out[i] = true, move end
  for _, move in ipairs(eggMoves or {}) do if not known[move] then new[#new + 1] = move end end
  if #new == 0 then return nil end
  out[math.min(#out + 1, 4)] = new[random(#new) + 1]
  return out
end

-- Puts the bonus on a wild `encounter` about to start.
local function bless(env, encounter, bonus)
  encounter.shinyRolls = bonus.rolls
  if bonus.perfect > 0 and not encounter.ivs then encounter.ivs = Chain.ivs(bonus.perfect, env.random) end
end

-- The egg move, by the species and level that will fight: adv_challenge's
-- WILD SCALING raises both between `startWild` and `start`, and takes the
-- moves off.
local function wrapStart(Bridge, env, due)
  local start = Bridge.start
  function Bridge.start(mod, game, encounter, opts)
    if due() and type(encounter) == "table" and not encounter.moves then
      local species = tonumber(encounter.species or encounter.id)
      encounter.moves = Chain.withEggMove(env.moves(species, encounter.level), env.eggMoves(species), env.random)
    end
    return start(mod, game, encounter, opts)
  end
end

local function counts(encounter, opts)
  if type(encounter) ~= "table" or encounter.roamer then return false end
  return not (opts and (opts.roamer or opts.frontier or opts.oldManTutorial or opts.tutorialKind))
end

-- `Bridge`, the engine's battle_bridge; `events`, the mod's; `save`, its
-- bucket; `env` = { on(), map(), random(n), moves(species, level),
-- eggMoves(species), rolledSpecies(encounter) }, the last one what a Pokemon
-- that WILD SCALING evolved on the map was before, nil for any other: the
-- chain goes by the species that lives there.  Answers { count(species) }, for
-- the card, rolls(species), the shiny rolls the next one gets, and
-- set(species, count), for a test (`exports.tests`); 0 ends it.  Installed
-- after Advance Shiny and ChainShiny, so that the shiny rolls come after the
-- bonus.
function Chain.install(Bridge, events, save, env)
  local fighting, eggMove
  local function count(species)
    local chain = save:get(KEY)
    return chain and chain.species == species and chain.map == env.map() and chain.count or 0
  end

  local startWild = Bridge.startWild
  function Bridge.startWild(mod, game, encounter, opts)
    fighting = nil
    if not (env.on() and counts(encounter, opts)) then return startWild(mod, game, encounter, opts) end
    local species = env.rolledSpecies(encounter) or tonumber(encounter.species or encounter.id)
    local bonus = Chain.bonus(count(species))
    bless(env, encounter, bonus)
    fighting, eggMove = species, bonus.eggMove
    return startWild(mod, game, encounter, opts)
  end
  wrapStart(Bridge, env, function()
    local due = eggMove
    eggMove = false
    return due
  end)

  events:on("battle.ended", function(battle)
    if not fighting then return end
    save:set(KEY, Chain.after(save:get(KEY), fighting, battle.result, env.map()))
    fighting = nil
  end)
  events:on("map.entered", function(entered)
    local chain = save:get(KEY)
    if chain and chain.map ~= entered.mapId then save:set(KEY, nil) end
  end)
  local function set(species, n)
    save:set(KEY, n > 0 and { species = species, count = math.min(Chain.MAX_COUNT, n), map = env.map() } or nil)
  end
  local function rolls(species) return env.on() and Chain.bonus(count(species)).rolls or 0 end
  return { count = count, rolls = rolls, set = set }
end

return Chain
