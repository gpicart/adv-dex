-- SHINY ODDS against stand-ins of the engine's modules: run from the
-- repository's root with luajit adv_shiny/tests/shiny_test.lua.
package.path = "./?.lua;" .. package.path
local Shiny = require("adv_shiny.src.Shiny")
local ShinyRoll = require("shared.ShinyRoll")
local t = require("shared.tests.kit").new()
local check = t.check

local WORD, UNOWN = 65536, 201
local ID, SECRET = 12345, 54321
local odds = "1"

local seed = 1
local function random() seed = (seed * 1103515245 % 2 ^ 32 + 24691) % 2 ^ 32; return math.floor(seed / WORD) end

local function letter(p)
  local function bits(shift) return math.floor(p / 2 ^ shift) % 4 end
  return (bits(24) * 64 + bits(16) * 16 + bits(8) * 4 + bits(0)) % 28
end

local session = { trainerId = ID, party = {} }
local given, started
local engine = {
  Rng = { Random = random, Random32 = function() return random() * WORD + random() end },
  Pokemon = {
    natureId = function(p) return p % 25 end,
    gender = function(_, p) return p % 256 < 31 and "F" or "M" end,
    picSpecies = function(species, p) return species == UNOWN and 412 + letter(p) or species end,
    playerSecretId = function() return SECRET end,
  },
  Runtime = { getSession = function() return session end },
  Bridge = { startWild = function(_, _, encounter) started = encounter; return true end },
  Roamer = {
    init = function(s) s.roamer = { species = 243, personality = 77 }; return true end,
    initRse = function() return false end,
  },
  Party = { giveMon = function(_, _, _, _, opts) given = opts; return true end },
  Breeding = { setInitialEggData = function() return { personality = 99 } end },
}
local force = {}
local maker = ShinyRoll.maker(engine, function() return odds end)
local roll = Shiny.wildRoll(maker, force)
-- Vivid Worlds, as far as this mod knows it.
local ready, filter, vivid = nil, nil, {}
function vivid.addSpawnFilter(_, fn) filter = fn; return true end
local mod = {
  events = { on = function(_, name, fn) if name == "game.ready" then ready = fn end end },
  find = function(id) return id == "wilds_of_hoenn" and { exports = vivid } or nil end,
}
local rolled = require("shared.SeenWild").install(mod, "adv_shiny", function(encounter) roll(encounter, 0) end)
Shiny.install(engine, maker, roll, rolled)
local key = bit.bxor(ID, SECRET)
local function shiny(p) return p ~= nil and ShinyRoll.isShiny(p, key) end

check(ShinyRoll.isShiny(5 * WORD + 5, 7) and not ShinyRoll.isShiny(5 * WORD + 5, 8), "the game's rule: under 8")

-- Every wild battle: shiny, and otherwise the Pokemon the game drew.
local bad, notShiny = 0, 0
for i = 1, 400 do
  local species = i % 2 == 0 and UNOWN or 25
  local p = engine.Rng.Random32()
  engine.Bridge.startWild(nil, nil, { species = species, personality = p })
  local q, P = started.personality, engine.Pokemon
  if not shiny(q) then notShiny = notShiny + 1 end
  if q % 25 ~= p % 25 or q % 2 ~= p % 2 or P.gender(species, q) ~= P.gender(species, p)
    or P.picSpecies(species, q) ~= P.picSpecies(species, p) or q < 0 or q >= WORD * WORD then bad = bad + 1 end
end
check(notShiny == 0, "ALWAYS: every wild one is shiny")
check(bad == 0, "nature, gender, ability and Unown letter stay")
-- A trainer who has no shiny of that letter and nature.
do
  local id = session.trainerId
  session.trainerId = bit.bxor(65532, SECRET)
  engine.Bridge.startWild(nil, nil, { species = UNOWN, personality = 2803111379 })
  local q = started.personality
  check(ShinyRoll.isShiny(q, 65532) and letter(q) == letter(2803111379), "the letter stays, with another nature")
  session.trainerId = id
end

local function battle(encounter, opts)
  engine.Bridge.startWild(nil, nil, encounter, opts)
  return started.personality
end
check(shiny(battle({ species = 13 })), "one the battle would draw itself")
check(battle({ species = 243, personality = 3, roamer = true }) == 3, "a roamer is not rolled again in battle")
check(battle({ species = 280, personality = 3 }, { frontier = true }) == 3, "not in the Battle Frontier")
check(battle({ species = 280, personality = 3 }, { tutorialKind = "wally" }) == 3, "not in Wally's lesson")
check(battle({ species = 13, personality = 3 }, { oldManTutorial = true }) == 3, "not in the old man's lesson")

-- The ones Vivid Worlds shows on the map.
local SEEN = { wildsOfHoenn = true, speciesLocked = true }
check(shiny(battle({ species = 13, personality = 3 }, SEEN)), "without its filter, in the battle")
ready()
check(shiny(filter({ species = 13, personality = 3 }).personality), "with it, when they appear")
check(battle({ species = 13, personality = 3 }, SEEN) == 3, "and not again in the battle")
check(shiny(battle({ species = 13, personality = 3 }, {})), "one not seen, in the battle as ever")
vivid.addSpawnFilter = nil
ready()
check(shiny(battle({ species = 13, personality = 3 }, SEEN)), "a Vivid Worlds without filters: in the battle")
vivid.addSpawnFilter = function(_, fn) filter = fn; return true end
ready()

engine.Roamer.init(session, 0)
check(shiny(session.roamer.personality), "a roamer, when it starts to roam")
check(engine.Roamer.initRse(session) == false, "no roamer made: nothing to roll")

engine.Party.giveMon(session, 1, 5, nil, { toPC = true })
check(given.toPC and shiny(given.fixedPersonality), "a gift, its options kept")
engine.Party.giveMon(session, 1, 5, nil, { fixedPersonality = 4 })
check(given.fixedPersonality == 4, "a personality the story fixes stays")
engine.Party.giveMon({ party = {} }, 1, 5)
check(given == nil, "a trade's scratch party is left alone")
check(shiny(engine.Breeding.setInitialEggData(session, 172, {}).personality), "a Day Care Egg")

odds = "game"
check(battle({ species = 13, personality = 3 }) == 3, "GAME: nothing changes")
engine.Party.giveMon(session, 1, 5)
check(given == nil, "GAME: gifts as they were")
force.shiny = true
check(battle({ species = 243, personality = 3, roamer = true }) == 3 and force.shiny,
  "a roamer does not spend the test's")
check(shiny(battle({ species = 13, personality = 3 })), "a test's next one is shiny, on GAME too")
check(battle({ species = 13, personality = 3 }) == 3, "and only that one")
force.shiny = true
check(shiny(filter({ species = 13, personality = 3 }).personality) and not force.shiny, "or the next one to appear")

odds = "64"
local hits, rolls = 0, 64000
for _ = 1, rolls do if ShinyRoll.hits(odds, random) then hits = hits + 1 end end
check(math.abs(hits / rolls * 64 - 1) < 0.15, ("1/64 comes out as 1 in %.1f"):format(rolls / hits))

-- The rolls that Advance DexNav's chain adds.
local function first() return 0 end
local function never() return 9999 end
check(not ShinyRoll.hitsWith("game", never, 7) and ShinyRoll.hitsWith("game", first, 1)
  and not ShinyRoll.hitsWith("game", first, 0),
  "extra rolls at the game's odds")
check(ShinyRoll.hitsWith("512", function() return 512 end, 1), "and at SHINY ODDS'")

t.finish()
