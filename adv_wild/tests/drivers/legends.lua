-- Driver: the legendaries and the event islands' tickets in the real game
-- (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_wild/tests/drivers/legends.lua
--
-- Prints PASS/FAIL lines, writes a screenshot of each spot to SHOT_DIR and
-- quits with the number of failures as the exit code.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local PREFIX = ({ emerald = "EM_", ruby = "RU_", sapphire = "SA_" })[VERSION] or "FR_"
local EMERALD, KANTO = VERSION == "emerald", PREFIX == "FR_"
-- `early`: one with the eight badges on NATIONAL; `late`: the map of one that
-- waits for the League; `harbor`: the sailor's map and where to stand.
local PLACES = KANTO and {
  early = { name = "Latios", map = "TWO_ISLAND_CAPE_BRINK", x = 8, y = 15 }, late = "POKEMON_MANSION_B1F",
  harbor = { map = "VERMILION_CITY", x = 22, y = 29 }, away = "PALLET_TOWN",
} or {
  early = { name = "Raikou", map = "ROUTE118", x = 52, y = 11 }, late = "MOSSDEEP_CITY",
  harbor = { map = "LILYCOVE_CITY_HARBOR", x = 13, y = 12 }, away = "PETALBURG_CITY",
}
local OWNER, SAILOR = "adv_wild:legends", "adv_wild:tickets"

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
  -- The spots come with the whole id, the places above without the prefix.
  local function mapId(name)
    return (name:find("^SEVII_") or name:find("^" .. PREFIX)) and name or PREFIX .. name
  end
  local function goTo(name, x, y, facing)
    Warp.request(Runtime._mod, game, mapId(name), x, y, facing, {})
    local there = untilTrue(function() return Objects._mapId == mapId(name) and not Warp.isBusy() end)
    U.wait(300)
    require("src.core.game3.field_view").flashLevel = 0
    return there
  end
  -- Off the map and on again, for the changes that count on entering.
  local function reenter(name, x, y, facing)
    goTo(PLACES.away, 10, 12, "down")
    return goTo(name, x, y, facing)
  end
  local function ours(name, owner)
    for _, def in ipairs(Objects.runtimeByMap[mapId(name)] or {}) do
      if def.owner == owner then return def end
    end
  end
  local function talking() return Space.vm and Space.vm._scriptKey ~= nil end

  local function before()
    local early = PLACES.early
    local function enter() return reenter(early.map, early.x, early.y, "up") end
    check(#exports.legends() == ((EMERALD or KANTO) and 1 or 3), "REGION: " .. #exports.legends() .. " spots")
    enter()
    check(not ours(early.map, OWNER), "no badges: no " .. early.name)
    for i = 1, 8 do setFlag(("FLAG_BADGE%02d_GET"):format(i)) end
    enter()
    check(not ours(early.map, OWNER), "eight badges on REGION: no " .. early.name)
    exports.setOption("wild", "national")
    enter()
    check(ours(early.map, OWNER) ~= nil, "eight badges on NATIONAL: " .. early.name)
    check(not ours(PLACES.late, OWNER), "before the League: nobody in " .. PLACES.late)
    check(not ours(PLACES.harbor.map, SAILOR), "before the League: no sailor")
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
  } or KANTO and { { 370, "FLAG_ENABLE_SHIP_NAVEL_ROCK" }, { 371, "FLAG_ENABLE_SHIP_BIRTH_ISLAND" } }
    or { { 275, "FLAG_SYS_HAS_EON_TICKET" } }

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
    goTo(PLACES.harbor.map, PLACES.harbor.x, PLACES.harbor.y, "up")
    check(ours(PLACES.harbor.map, SAILOR) ~= nil, "after the League: the sailor")
    local Collision = require("src.core.game3.collision")
    check(not Collision.isWater(PLACES.harbor.x, PLACES.harbor.y - 1), "on dry land")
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
    local gone = EMERALD and "FLAG_DEFEATED_LUGIA" or KANTO and "FLAG_LUGIA_FLEW_AWAY" or 206
    setFlag(gone)
    reenter(PLACES.harbor.map, PLACES.harbor.x, PLACES.harbor.y, "up")
    check(not getFlag(gone), "an island's Pokemon that was not caught is back")
  end

  -- Kanto's beasts roam one after the other.
  local function beasts()
    local Roamer, Dex = require("src.core.game3.roamer"), require("src.core.game3.dex")
    local function roaming() return session.roamer and session.roamer.active and session.roamer.species end
    local function enter() return reenter(PLACES.harbor.map, PLACES.harbor.x, PLACES.harbor.y, "up") end
    local function fightIt(result)
      Bridge.startWild(Runtime._mod, game, Roamer.instance(session), {})
      check(untilTrue(function() return Battle.isActive() end), "a battle with the roaming one")
      Bridge.finishPending(result)
      untilTrue(function() return not Battle.isActive() end)
      U.wait(60)
    end
    check(not roaming(), "none roams before the story's")
    Roamer.init(session, 1)
    for _, name in ipairs({ "RAIKOU", "ENTEI", "SUICUNE" }) do
      local species = Pokemon.speciesFromName(name)
      check(roaming() == species, name .. " roams")
      fightIt("win")
      enter()
      check(roaming() == species, name .. " roams again after fainting")
      fightIt("catch")
      Dex.setCaught(session.dex, species)
      enter()
    end
    check(not roaming(), "the three caught: none roams")
  end

  local function areaKanto()
    local areas = require("src.core.game3.pokedex_data").getWildAreasForSpecies
    for _, spot in ipairs(exports.legends()) do
      local found = areas(Pokemon.speciesFromName(spot.name))
      check(#found == 1, ("AREA: %s's place (%s)"):format(spot.name, table.concat(found, " ")))
    end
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
    session, exports = Runtime.getSession(), game.mods.exports.adv_wild
    require("src.core.game3.party").giveMon(session, Pokemon.speciesFromName("METAGROSS"), 80, "METAGROSS")
    before()
    tickets()
    islands()
    if KANTO then beasts() areaKanto() else area() end
    for _, spot in ipairs(exports.legends()) do visit(spot) end
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  finish()
end
