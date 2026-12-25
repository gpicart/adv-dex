-- SHINY ODDS (docs/dev/dex-plan.md, "Shiny"): one more roll, on top of the
-- game's 1 in 8192, wherever a Pokemon is made for the player.
--
-- In Gen 3 a Pokemon is shiny when its personality value fits the trainer's
-- ID.  So a roll that hits looks for a personality that does, and that gives
-- the same nature, gender, ability and Unown letter as the one the game drew.
-- The Pokemon is then truly shiny: in the PC, in a link and without the mod.
--
-- The roll happens once, where the Pokemon is made:
--   * every wild battle, scripted ones too (`BattleBridge.startWild`);
--   * roaming Pokemon, when they start to roam (`Roamer.init`, `initRse`);
--   * gifts, starters, prizes, fossils and gift Eggs (`Party.giveMon`);
--   * the Day Care's Eggs (`Breeding.setInitialEggData`).
-- Not in trades, the Battle Frontier or the catching tutorial.
local Shiny = {}

local WORD = 65536
local xor = bit.bxor

-- pokefirered/src/pokemon.c:6062 IsShinyOtIdPersonality.  `key` is the
-- trainer's two ID halves, one xor the other.
function Shiny.isShiny(personality, key)
  return xor(key, xor(math.floor(personality / WORD), personality % WORD)) < 8
end

-- The nearest shiny personality `same` accepts, going up from the game's own
-- lower half; the game's own when there is none.
function Shiny.find(personality, key, same)
  if Shiny.isShiny(personality, key) then return personality end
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
function Shiny.hits(odds, random)
  local n = tonumber(odds)
  return n ~= nil and random() % n == 0
end

-- The same with `extra` more rolls, each at the game's odds and at SHINY
-- ODDS': the DexNav's chain gives them (adv_dex/src/nav/Chain.lua).
function Shiny.hitsWith(odds, random, extra)
  for _ = 1, extra or 0 do
    if random() < 8 or Shiny.hits(odds, random) then return true end
  end
  return Shiny.hits(odds, random)
end

-- What the four places below share.
local function newMaker(engine, odds)
  local Pokemon, Rng = engine.Pokemon, engine.Rng
  local maker = {}

  local function keyOf(session)
    local id = tonumber(session.trainerId or session.id or session.playerId) or 0
    return xor(id % WORD, Pokemon.playerSecretId(session) % WORD)
  end

  -- A shiny stand-in for `personality`, nil when the roll misses (and the
  -- `extra` ones with it).  `sure`: no roll, it is one.
  function maker.roll(session, species, personality, extra, sure)
    if not (session and (sure or Shiny.hitsWith(odds(), Rng.Random, extra))) then return nil end
    local p = (tonumber(personality) or Rng.Random32()) % (WORD * WORD)
    local nature, gender = Pokemon.natureId(p), Pokemon.gender(species, p)
    local look = Pokemon.picSpecies(species, p)
    return Shiny.find(p, keyOf(session), function(q)
      return q % 2 == p % 2 and Pokemon.natureId(q) == nature
        and Pokemon.gender(species, q) == gender and Pokemon.picSpecies(species, q) == look
    end)
  end

  function maker.session() return engine.Runtime.getSession() end
  return maker
end

-- A roaming Pokemon was rolled when it started to roam.
local function rollsInBattle(encounter, opts)
  if type(encounter) ~= "table" or encounter.roamer then return false end
  return not (opts and (opts.roamer or opts.frontier or opts.oldManTutorial or opts.tutorialKind))
end

-- `force.shiny`: the next one is shiny, once (`exports.tests`).
local function wrapWild(Bridge, maker, force)
  local startWild = Bridge.startWild
  function Bridge.startWild(mod, game, encounter, opts)
    if rollsInBattle(encounter, opts) then
      local species = encounter.species or encounter.id
      local shiny = maker.roll(maker.session(), species, encounter.personality, encounter.shinyRolls,
        force.shiny)
      force.shiny = nil
      encounter.personality = shiny or encounter.personality
    end
    return startWild(mod, game, encounter, opts)
  end
end

local function wrapRoamer(Roamer, maker)
  for _, name in ipairs({ "init", "initRse" }) do
    local init = Roamer[name]
    Roamer[name] = function(session, ...)
      local made = init(session, ...)
      local roamer = made and session.roamer
      if roamer then
        roamer.personality = maker.roll(session, roamer.species, roamer.personality) or roamer.personality
      end
      return made
    end
  end
end

-- Trades and Eggs are built on a scratch session, so only the player's own
-- counts here.
local function wrapGifts(Party, maker)
  local giveMon = Party.giveMon
  function Party.giveMon(session, species, level, nickname, opts)
    if session == maker.session() and not (opts and opts.fixedPersonality) then
      local personality = maker.roll(session, tonumber(species) or 1)
      if personality then
        local own = { fixedPersonality = personality }
        for key, value in pairs(opts or {}) do own[key] = value end
        opts = own
      end
    end
    return giveMon(session, species, level, nickname, opts)
  end
end

local function wrapEggs(Breeding, maker)
  local setInitialEggData = Breeding.setInitialEggData
  function Breeding.setInitialEggData(session, species, dc)
    local egg = setInitialEggData(session, species, dc)
    if egg then egg.personality = maker.roll(session, species, egg.personality) or egg.personality end
    return egg
  end
end

-- `engine`: its modules Bridge (battle_bridge), Breeding, Party, Pokemon,
-- Rng, Roamer and Runtime.  `odds()`: SHINY ODDS' value.  `force`: what a
-- test asks for (optional).
function Shiny.install(engine, odds, force)
  local maker = newMaker(engine, odds)
  wrapWild(engine.Bridge, maker, force or {})
  wrapRoamer(engine.Roamer, maker)
  wrapGifts(engine.Party, maker)
  wrapEggs(engine.Breeding, maker)
end

return Shiny
