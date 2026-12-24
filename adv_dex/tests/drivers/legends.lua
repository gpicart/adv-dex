-- Driver: the legendaries and the event islands' tickets in the real game
-- (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire tools/driver.sh adv_dex/tests/drivers/legends.lua
--
-- Prints PASS/FAIL lines, writes a screenshot of each spot to SHOT_DIR and
-- quits with the number of failures as the exit code.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local PREFIX = ({ emerald = "EM_", ruby = "RU_", sapphire = "SA_" })[VERSION]
local EMERALD = VERSION == "emerald"
local OWNER, SAILOR = "adv_dex:legends", "adv_dex:tickets"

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
  local Space = require("src.core.game3.scripting.space")
  local Flags = require("src.core.game3.scripting.flags")
  local Objects = require("src.core.game3.objects")
  local Pokemon = require("src.core.game3.pokemon")
  local Battle = require("src.core.game3.battle")
  local Bridge = require("src.core.game3.battle_bridge")
  local Bag = require("src.core.game3.bag")
  local Warp = require("src.core.game3.warp")
  local session, exports

  local function shot(name)
    U.still(game, ("%s/%s-%s.png"):format(SHOTS, VERSION, name))
  end
  local function flag(name) return tonumber(name) or Flags.active(session).IDS[name] end
  local function getFlag(name) return Flags.getFlag(Space.getStore(), nil, flag(name)) end
  local function setFlag(name, on) Flags.setFlag(Space.getStore(), nil, flag(name), on ~= false) end
  local function goTo(name, x, y, facing)
    Warp.request(Runtime._mod, game, PREFIX .. name, x, y, facing, {})
    local there = untilTrue(function() return Objects._mapId == PREFIX .. name and not Warp.isBusy() end)
    U.wait(300)
    require("src.core.game3.field_view").flashLevel = 0
    return there
  end
  -- Off the map and on again, for the changes that count on entering.
  local function reenter(name, x, y, facing)
    goTo("LILYCOVE_CITY_MART" == name and "ROUTE118" or "PETALBURG_CITY", 10, 12, "down")
    return goTo(name, x, y, facing)
  end
  local function ours(name, owner)
    for _, def in ipairs(Objects.runtimeByMap[PREFIX .. name] or {}) do
      if def.owner == owner then return def end
    end
  end
  local function talking() return Space.vm and Space.vm._scriptKey ~= nil end

  local function before()
    check(#exports.legends() == (EMERALD and 1 or 3), "REGION: " .. #exports.legends() .. " spots")
    goTo("ROUTE118", 52, 11, "up")
    check(not ours("ROUTE118", OWNER), "no badges: no Raikou")
    for i = 1, 8 do setFlag(("FLAG_BADGE%02d_GET"):format(i)) end
    reenter("ROUTE118", 52, 11, "up")
    check(not ours("ROUTE118", OWNER), "eight badges on REGION: no Raikou")
    exports.setOption("wild", "national")
    reenter("ROUTE118", 52, 11, "up")
    check(ours("ROUTE118", OWNER) ~= nil, "eight badges on NATIONAL: Raikou")
    check(not ours("MOSSDEEP_CITY", OWNER), "before the League: no Jirachi")
    check(not ours("LILYCOVE_CITY_HARBOR", SAILOR), "before the League: no sailor")
    setFlag("FLAG_SYS_GAME_CLEAR")
  end

  -- Talks to it; ends the battle with `result` and leaves the field ready.
  local function fight(spot, result)
    U.tap(game, "a")
    if not check(untilTrue(function() return Battle.isActive() end), spot.name .. ": the battle starts") then return end
    local foe = Battle.getState().foeParty[1]
    check((foe.species or foe.speciesId) == Pokemon.speciesFromName(spot.name) and foe.level == spot.level,
      ("%s at level %s"):format(spot.name, tostring(foe.level)))
    Bridge.finishPending(result)
    untilTrue(function() return not Battle.isActive() and not talking() end)
    U.wait(60)
  end

  local function visit(spot)
    if not check(goTo(spot.map, spot.x, spot.y + 1, "up"), spot.name .. ": " .. spot.map) then return end
    if not check(ours(spot.map, OWNER) ~= nil, spot.name .. " stands there") then return end
    local art = require("src.core.game3.ow_sprites").getDraw(Objects.at(spot.x, spot.y).graphicsId)
    check(art and art.image == Pokemon.icon(Pokemon.speciesFromName(spot.name)).image, spot.name .. " has its own look")
    shot(spot.name)
    fight(spot, "run")
    check(ours(spot.map, OWNER) ~= nil, spot.name .. " stays after running")
    fight(spot, "catch")
    check(ours(spot.map, OWNER) == nil and Objects.at(spot.x, spot.y) == nil, spot.name .. " leaves once caught")
    reenter(spot.map, spot.x, spot.y + 1, "up")
    check(ours(spot.map, OWNER) == nil, spot.name .. " does not come back")
  end

  local TICKETS = EMERALD and {
    { 275, "FLAG_ENABLE_SHIP_SOUTHERN_ISLAND" }, { 371, "FLAG_ENABLE_SHIP_BIRTH_ISLAND" },
    { 370, "FLAG_ENABLE_SHIP_NAVEL_ROCK" }, { 376, "FLAG_ENABLE_SHIP_FARAWAY_ISLAND" },
  } or { { 275, "FLAG_SYS_HAS_EON_TICKET" } }

  local function talk()
    U.tap(game, "a")
    untilTrue(talking, 60)
    for _ = 1, 60 do
      if not talking() then break end
      U.tap(game, "a")
      U.wait(20)
    end
    U.wait(30)
  end

  local function tickets()
    goTo("LILYCOVE_CITY_HARBOR", 13, 12, "up")
    check(ours("LILYCOVE_CITY_HARBOR", SAILOR) ~= nil, "after the League: the sailor")
    shot("sailor")
    for _, row in ipairs(TICKETS) do
      check(not Bag.has(session.bag, row[1], 1), "no ticket " .. row[1] .. " yet")
      talk()
      check(Bag.has(session.bag, row[1], 1) and getFlag(row[2]), "ticket " .. row[1] .. " and its ferry")
    end
    U.tap(game, "a")
    U.wait(240)
    shot("sailor-done")
    talk()
  end

  local function islands()
    local gone = EMERALD and "FLAG_DEFEATED_LUGIA" or 206
    setFlag(gone)
    reenter("LILYCOVE_CITY_HARBOR", 13, 12, "up")
    check(not getFlag(gone), "an island's Pokemon that was not caught is back")
  end

  local function area()
    local Area = require("src.ui.game3.rse.pokedex_area")
    local ctx = { encounters = {}, groups = { towns = 0, dungeons = 24, special = 26 }, NONE = 213,
      flag = function() end, mapsecOf = function(_, num) return num end, correct = function(sec) return sec end }
    local found = Area.findMapsWithMon(Pokemon.speciesFromName("RAIKOU"), ctx)
    check(#found.overworld == 1, "AREA: Raikou's route")
  end

  local ok, err = xpcall(function()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end),
      "field reached") then return end
    U.wait(120)
    session, exports = Runtime.getSession(), game.mods.exports.adv_dex
    require("src.core.game3.party").giveMon(session, Pokemon.speciesFromName("METAGROSS"), 80, "METAGROSS")
    before()
    tickets()
    islands()
    area()
    for _, spot in ipairs(exports.legends()) do visit(spot) end
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  finish()
end
