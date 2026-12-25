-- Driver: SHINY ODDS in the real game (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_shiny/tests/drivers/shiny.lua
--
-- With ALWAYS: a real wild battle, then every way the engine makes a Pokemon
-- (wild, scripted, roaming, gift, gift Egg, Day Care Egg and its hatching), each read with the
-- engine's own Pokemon.isShiny.  Then the odds over many gifts, and GAME.
-- A screenshot goes to SHOT_DIR.  Prints PASS/FAIL lines and quits with the
-- count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
local UNOWN = 201

return function(game)
  local fails, checks = 0, 0
  local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print((cond and "PASS " or "FAIL ") .. VERSION .. ": " .. msg)
    return cond
  end
  local function finish()
    print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
    love.event.quit(fails == 0 and 0 or 1)
  end
  local U = require("tests.drivers.util")
  local function untilTrue(fn, limit)
    for _ = 1, limit or 1500 do
      if fn() then return true end
      U.wait(1)
    end
    return false
  end

  local Runtime = require("src.core.game3.runtime")
  local Pokemon = require("src.core.game3.pokemon")
  local Party = require("src.core.game3.party")
  local Bridge = require("src.core.game3.battle_bridge")
  local Breeding = require("src.core.game3.breeding")
  local Rng = require("src.core.game3.rng")
  local session, setOption

  -- As the engine will read it once it is the player's.
  local function shiny(personality)
    return Pokemon.isShiny({
      species = 1, personality = personality,
      otId = session.trainerId, otSecretId = Pokemon.playerSecretId(session),
    })
  end

  local function gift(species)
    session.party = {}
    local _, _, mon = Party.giveMon(session, species or 25, 10)
    return mon
  end

  local function realBattle()
    gift(25)
    local Battle = require("src.core.game3.battle")
    Bridge.startWild(Runtime._mod, game, { species = Pokemon.speciesFromName("PONYTA"), level = 5 }, {})
    if not check(untilTrue(Battle.isActive, 600), "a wild battle starts") then return end
    local foe = Battle.getState().enemy.mon
    check(Pokemon.isShiny(foe), "the wild PONYTA is shiny")
    U.wait(420)
    U.shot(game, SHOTS .. "/" .. VERSION .. "-shiny-wild.png")
    U.wait(2)
    Bridge.finishPending("win")
    untilTrue(function() return not Battle.isActive() end, 600)
  end

  -- Many wild ones without playing their battles.
  local function manyWild()
    local start, seen, bad = Bridge.start, 0, 0
    Bridge.start = function() return true end
    for i = 1, 300 do
      local species = i % 3 == 0 and UNOWN or i
      if not Pokemon.speciesMeta(species) then species = 25 end
      local p = Rng.Random32()
      local wild = { species = species, level = 5, personality = p }
      Bridge.startWild(nil, game, wild, i % 2 == 0 and { wildScripted = true } or {})
      local q = wild.personality
      if shiny(q) then seen = seen + 1 end
      -- An Unown's nature may have to change (src/shared/ShinyRoll.lua).
      if (species ~= UNOWN and Pokemon.natureId(q) ~= Pokemon.natureId(p))
        or Pokemon.gender(species, q) ~= Pokemon.gender(species, p)
        or Pokemon.abilityId(species, q) ~= Pokemon.abilityId(species, p)
        or Pokemon.picSpecies(species, q) ~= Pokemon.picSpecies(species, p) then bad = bad + 1 end
    end
    Bridge.start = start
    check(seen == 300, "300 wild and scripted: " .. seen .. " shiny")
    check(bad == 0, "nature, gender, ability and Unown letter stay: " .. bad .. " changed")
  end

  local function roamer()
    local Roamer = require("src.core.game3.roamer")
    if KANTO then Roamer.init(session, 1) else Roamer.initRse(session, true) end
    check(shiny(session.roamer.personality), "the roaming " .. tostring(Pokemon.keyName(session.roamer.species)))
    local before = session.roamer.personality
    check(Roamer.instance(session).personality == before, "the same one each time it is met")
    session.roamer = nil
  end

  local function eggs()
    session.party = {}
    local _, _, egg = Party.giveEgg(session, 172, {})
    check(Pokemon.isShiny(egg), "a gift Egg")
    Breeding.hatchMon(session, egg)
    check(not egg.isEgg and Pokemon.isShiny(egg), "still shiny once hatched")
    local bred = Breeding.setInitialEggData(session, 172, { offspringPersonality = 4321, mons = {} })
    check(Pokemon.isShiny(bred), "a Day Care Egg")
    Breeding.hatchMon(session, bred)
    check(not bred.isEgg and Pokemon.isShiny(bred), "still shiny once hatched")
    session.party = {}
  end

  local function countGifts(n)
    local seen = 0
    for _ = 1, n do if Pokemon.isShiny(gift()) then seen = seen + 1 end end
    return seen
  end

  local function always()
    setOption("shinyOdds", "1")
    realBattle()
    manyWild()
    roamer()
    check(countGifts(50) == 50, "50 gifts, all shiny")
    local mon = gift()
    check(mon.nature == Pokemon.natureId(mon.personality)
      and mon.ability == Pokemon.abilityId(25, mon.personality), "a gift's nature and ability are its own")
    eggs()
  end

  local ok, err = xpcall(function()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end),
      "field reached") then return end
    U.wait(120)
    session, setOption = Runtime.getSession(), game.mods.exports.adv_shiny.setOption
    always()
    setOption("shinyOdds", "16")
    local seen = countGifts(3200)
    check(seen > 140 and seen < 260, "1/16 over 3200 gifts: " .. seen .. " (200 expected)")
    setOption("shinyOdds", "game")
    seen = countGifts(3200)
    check(seen <= 4, "GAME over 3200 gifts: " .. seen)
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  finish()
end
