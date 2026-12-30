-- Driver: the DexNav with WILD SCALING in the real game (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_dexnav/tests/drivers/scaled.lua \
--     <adv-challenge's checkout>/adv_scaling
--
-- Compares what it shows with thousands of the engine's own encounters, raised
-- as a battle raises them, and calls one that evolved and its base from the
-- card.  Prints PASS/FAIL lines, writes screenshots to SHOT_DIR and quits
-- with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
local PREFIX = KANTO and "FR_" or VERSION == "emerald" and "EM_" or VERSION == "ruby" and "RU_" or "SA_"
local MAPS = KANTO and { "ROUTE_1", "ROUTE_6", "ROUTE_24" } or { "ROUTE102", "ROUTE110", "ROUTE117" }
local LEVEL, ROLLS, SQUIRTLE = 45, 10000, 7

return function(game)
  local fails, checks = 0, 0
  local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print((cond and "PASS " or "FAIL ") .. VERSION .. ": " .. msg)
    return cond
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
  local Space = require("src.core.game3.scripting.space")
  local Flags = require("src.core.game3.scripting.flags")
  local Battle = require("src.core.game3.battle")
  local Bridge = require("src.core.game3.battle_bridge")
  local Dex = require("src.core.game3.dex")
  local Encounters = require("src.core.game3.encounters")
  local Map = require("src.core.game3.map")
  local Party = require("src.core.game3.party")
  local Pokemon = require("src.core.game3.pokemon")
  local Stack = require("src.ui.game3.stack")
  local StartMenu = require("src.ui.game3.start_menu")
  local Warp = require("src.core.game3.warp")
  local session, scaling

  local function press(key) U.tap(game, key); U.wait(4) end
  local function shot(name) U.still(game, ("%s/%s-scaled-%s.png"):format(SHOTS, VERSION, name)) end
  local function goTo(map)
    Warp.request(Runtime._mod, game, map, 8, 8, "down", {})
    untilTrue(function() return Map.current == map and not Warp.isBusy() end)
    U.wait(200)
  end
  local function open()
    press("start")
    if not untilTrue(function() return Stack.has("start") end, 300) then return nil end
    for i, entry in ipairs(StartMenu.ENTRIES) do if entry.id == "dexnav" then StartMenu.cursor = i end end
    press("a")
    local top = Stack.top()
    return top and top.id == "adv_dexnav" and top.mod or nil
  end
  local function leave()
    for _ = 1, 4 do if Stack.top() then press("b") end end
    U.wait(10)
  end

  -- The engine's rolls on the grass as their battles would start, through
  -- every mod: species -> { count, min, max }.
  local function fought(map)
    local out, total, start = {}, 0, Bridge.start
    local encounter
    Bridge.start = function(_, _, wild) encounter = wild end
    for _ = 1, ROLLS do
      local roll = Encounters.rollSweetScent(map)
      encounter = nil
      if roll then Bridge.startWild(Runtime._mod, game, { species = roll.species, level = roll.level }, {}) end
      if encounter then
        local own = out[encounter.species] or { count = 0, min = 100, max = 0 }
        out[encounter.species], total = own, total + 1
        own.count = own.count + 1
        own.min, own.max = math.min(own.min, encounter.level), math.max(own.max, encounter.level)
      end
    end
    Bridge.start = start
    return out, total
  end

  local function sameAsFights(screen, map)
    local rolled, total = fought(map)
    local good, known = total > 0, {}
    for _, row in ipairs(screen.view.ways[1].rows) do
      local own = rolled[row.species]
      known[row.species] = true
      local fits = own and math.abs(own.count / total * 100 - row.share) < 1.5
        and own.min == row.min and own.max == row.max
      if not fits then
        good = false
        print(("  %s: %.1f%% LV %d-%d, fights %.1f%% LV %d-%d"):format(Pokemon.name(row.species), row.share, row.min,
          row.max, own and own.count / total * 100 or 0, own and own.min or 0, own and own.max or 0))
      end
    end
    -- A shiny WURMPLE goes by its personality, the others by the map.
    for species, own in pairs(rolled) do
      if not known[species] and own.count > total / 1000 then
        good = false
        print(("  %s is not shown: %d LV %d-%d"):format(Pokemon.name(species), own.count, own.min, own.max))
      end
    end
    return good
  end

  -- The cursor on the first one that evolved.
  local function toEvolved(screen)
    for _ = 1, 40 do
      local way, row = screen.view.cursor:at()
      if way.key == "land" and row.base then return row end
      press("right")
    end
  end

  -- The battle that `button` starts from the card of one that evolved.
  local function call(button, name)
    local screen = open()
    local row = screen and toEvolved(screen)
    if not check(row, name .. ": one that evolved") then return end
    press("a")
    shot("card-" .. name)
    press(button)
    if not check(untilTrue(function() return Battle.isActive() end, 600), name .. ": the battle starts") then return end
    local foe = Battle.getState().foeParty[1]
    local species = foe.species or foe.speciesId
    check(species == (button == "a" and row.species or row.base) and foe.level >= row.min and foe.level <= row.max,
      ("%s: %s at level %d"):format(name, Pokemon.name(species), foe.level))
    U.wait(240)
    shot("battle-" .. name)
    Bridge.finishPending("win")
    untilTrue(function() return not Battle.isActive() end)
    U.wait(80)
    return row
  end

  local function chained(row)
    local chain = game.mods.modSave.adv_dexnav.chain
    check(chain and chain.count == 2 and chain.species == row.lives, "both count on one chain")
  end

  local function shows()
    local evolved
    for _, name in ipairs(MAPS) do
      local map = PREFIX .. name
      goTo(map)
      local screen = open()
      if check(screen, map .. ": it opens") then
        check(sameAsFights(screen, map), map .. ": who it shows is who fights, as often and at those levels")
        if toEvolved(screen) then evolved = evolved or map end
        shot("area-" .. name)
      end
      leave()
    end
    return evolved
  end

  local function off(map)
    scaling.setOption("wildScaling", "off")
    goTo(map)
    local good = true
    for _, way in ipairs(open().view.ways) do
      for _, row in ipairs(way.rows) do good = good and not row.base and not row.rolls end
    end
    check(good, "WILD SCALING off: the game's own")
    leave()
  end

  untilTrue(function() return game.phase == "boot" and game.boot end)
  game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
  untilTrue(function() session = Runtime.getSession(); return session and game.phase == "field" end)
  scaling = game.mods.exports.adv_scaling
  if check(scaling and scaling.wildPreview, "Advance Scaling is there") then
    for _, what in ipairs({ "POKEDEX", "POKEMON" }) do
      Flags.setFlag(Space.getStore(), nil, Flags.active(session).IDS["FLAG_SYS_" .. what .. "_GET"], true)
    end
    -- The maps' trainers look the other way.
    require("src.core.game3.trainer_sight").check = function() end
    for species = 1, 386 do Dex.setSeen(session.dex, species) end
    Party.giveMon(session, SQUIRTLE, LEVEL)
    scaling.setOption("wildScaling", "on")
    local map = shows()
    if check(map, "somebody evolves on one of the maps") then
      goTo(map)
      local row = call("a", "evolved")
      if row and call("select", "base") then chained(row) end
      off(map)
    end
  end
  print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
