-- Driver: SHINY ODDS with Vivid Worlds, whose wild Pokemon are on the map
-- before their battle (tools/driver.sh).  Its folder, unpacked from its own
-- Release, goes after the driver:
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen \
--     tools/driver.sh adv_shiny/tests/drivers/vivid_worlds.lua <wilds_of_hoenn folder>
--
-- LAND and AWAY change the two maps it uses (Johto's JO_ROUTE_30 and
-- JO_ROUTE_29, with A Tale Across the Sea as one more folder).
--
-- With ALWAYS, the ones that appear are drawn shiny and the one touched is the
-- one in the battle; one that appeared plain stays plain in its battle; then
-- the odds and the DexNav's chain over many.  Screenshots go to SHOT_DIR.
-- Prints PASS/FAIL lines and quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
local PREFIX = KANTO and "FR_" or VERSION == "emerald" and "EM_" or VERSION == "ruby" and "RU_" or "SA_"
local LAND = os.getenv("LAND") or KANTO and "FR_ROUTE_6" or PREFIX .. "ROUTE119"
local AWAY = os.getenv("AWAY") or KANTO and "FR_ROUTE_5" or PREFIX .. "ROUTE118"
local SEEN = { wildsOfHoenn = true, speciesLocked = true }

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
  local Battle = require("src.core.game3.battle")
  local Bridge = require("src.core.game3.battle_bridge")
  local Map = require("src.core.game3.map")
  local Party = require("src.core.game3.party")
  local Player = require("src.core.game3.player")
  local Pokemon = require("src.core.game3.pokemon")
  local Warp = require("src.core.game3.warp")
  local session, vivid, setOdds

  local function shiny(personality)
    return Pokemon.isShiny({
      species = 1, personality = personality,
      otId = session.trainerId, otSecretId = Pokemon.playerSecretId(session),
    })
  end

  local function goTo(map, cell)
    Warp.request(Runtime._mod, game, map, cell and cell.x or 8, cell and cell.y or 8, "down", {})
    untilTrue(function() return Map.current == map and not Warp.isBusy() end)
    U.wait(60)
  end

  -- The ones on the map that can be fought: not a group's other members.
  local function onMap()
    local out = {}
    for _, e in pairs(vivid.spawnManager.entities) do
      if not e.rider and not e.roamer then out[#out + 1] = e end
    end
    return out
  end

  -- A map entered anew, among its grass, with everyone on it drawn at these
  -- odds.
  local grass
  local function fill(odds)
    setOdds(odds)
    if not grass then
      goTo(LAND)
      local cells = vivid.spawnManager.source:eligibleCells("land")
      grass = cells[math.ceil(#cells / 2)]
    end
    goTo(AWAY)
    goTo(LAND, grass)
    untilTrue(function() return #onMap() >= 4 end, 6000)
    return onMap()
  end

  -- How many of `list` are shiny, and are drawn with the shiny sheet.
  local function count(list)
    local real, drawn = 0, 0
    for _, e in ipairs(list) do
      if shiny(e.personality) then real = real + 1 end
      if e.renderer and (e.renderer:imagePath() or ""):find("shiny", 1, true) then drawn = drawn + 1 end
    end
    return real, drawn
  end

  -- The battle of touching one; answers the Pokemon in it.
  local function fight(entity)
    vivid.battleTrigger:onPlayerBumped(entity)
    if not check(untilTrue(Battle.isActive, 900), "touching it starts its battle") then return nil end
    return Battle.getState().enemy.mon
  end
  local function leaveBattle()
    Bridge.finishPending("win")
    untilTrue(function() return not Battle.isActive() end)
    U.wait(80)
  end

  local function seenShiny()
    local list = fill("1")
    local real, drawn = count(list)
    check(#list >= 4 and real == #list and drawn == #list,
      ("ALWAYS: %d on the map, %d shiny, %d drawn shiny"):format(#list, real, drawn))
    U.wait(200)
    U.still(game, ("%s/%s-vivid-map.png"):format(SHOTS, VERSION))
    local entity = onMap()[1]
    local personality = entity.personality
    local foe = fight(entity)
    if not foe then return end
    check(foe.personality == personality and Pokemon.isShiny(foe), "the same one, shiny, in the battle")
    U.wait(420)
    U.still(game, ("%s/%s-vivid-battle.png"):format(SHOTS, VERSION))
    leaveBattle()
  end

  local function seenPlain()
    local list = fill("game")
    local _, drawn = count(list)
    check(#list >= 4 and drawn == 0, ("GAME: %d on the map, %d drawn shiny"):format(#list, drawn))
    setOdds("1")
    local entity = list[1]
    local foe = vivid.spawnManager.entities[entity.id] and fight(entity)
    if not foe then return end
    check(foe.personality == entity.personality and not Pokemon.isShiny(foe),
      "one seen plain is not rolled again in the battle")
    leaveBattle()
  end

  -- `n` of `species` through the way Vivid Worlds places one, and its battle
  -- without playing it: how many shiny, and how many the battle changed.
  local function many(n, species)
    local start, seen, changed = Bridge.start, 0, 0
    Bridge.start = function() return true end
    for _ = 1, n do
      local e = vivid.spawnManager:placePhenomenon("land", Player.cellX or 0, Player.cellY or 0, species, 5)
      if e.shiny then seen = seen + 1 end
      local wild = { species = e.species, level = 5, personality = e.personality }
      Bridge.startWild(nil, game, wild, SEEN)
      if wild.personality ~= e.personality then changed = changed + 1 end
      vivid.spawnManager:despawn(e.id)
    end
    Bridge.start = start
    return seen, changed
  end

  local function odds()
    setOdds("16")
    local seen, changed = many(3200, 25)
    check(seen > 140 and seen < 260, "1/16 over 3200: " .. seen .. " (200 expected)")
    check(changed == 0, "no battle rolls again: " .. changed .. " changed")
    local dexNav = game.mods.exports.adv_dexnav
    if not dexNav then return end
    setOdds("2")
    dexNav.tests.setChain(25, 500)
    seen, changed = many(100, 25)
    check(seen > 90 and changed == 0, ("a long DexNav chain at 1/2: %d of 100"):format(seen))
    dexNav.tests.setChain(25, 0)
  end

  local ok, err = xpcall(function()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end),
      "field reached") then return end
    session, vivid = Runtime.getSession(), game.mods.exports.wilds_of_hoenn
    setOdds = function(value) game.mods.exports.adv_shiny.setOption("shinyOdds", value) end
    if not check(vivid and vivid.engineReady, "Vivid Worlds is on") then return end
    setOdds("game")
    Party.giveMon(session, 25, 60)
    seenShiny()
    seenPlain()
    odds()
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  finish()
end
