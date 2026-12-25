-- Driver: where the DexNav opens from (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_dexnav/tests/drivers/places.lua
--
-- SELECT with the pad: put on the button, opened from the map, an item in
-- its place and back.  In Hoenn the PokeNav: the START row moves there, the
-- entry in both of the menu's sizes, the rows around it, and a call from it.
-- Prints PASS/FAIL lines, writes screenshots to SHOT_DIR and quits with the
-- count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
local EMERALD = VERSION == "emerald"
local ROUTE = KANTO and "FR_ROUTE_6" or (EMERALD and "EM_" or VERSION == "ruby" and "RU_" or "SA_") .. "ROUTE119"
local OLD_ROD, SQUIRTLE, LAYER = 262, 7, "adv_dexnav"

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
  local Battle = require("src.core.game3.battle")
  local Bridge = require("src.core.game3.battle_bridge")
  local Bag = require("src.core.game3.bag")
  local Field = require("src.core.game3.field")
  local Map = require("src.core.game3.map")
  local Stack = require("src.ui.game3.stack")
  local StartMenu = require("src.ui.game3.start_menu")
  local Warp = require("src.core.game3.warp")
  local session, exports

  local function press(key, rest) U.tap(game, key); U.wait(rest or 6) end
  local function shot(name) U.still(game, ("%s/%s-places-%s.png"):format(SHOTS, VERSION, name)) end
  local function top() local layer = Stack.top(); return layer and layer.id end
  local function setFlag(name)
    local id = Flags.active(session).IDS[name]
    if id then Flags.setFlag(Space.getStore(), nil, id, true) end
  end
  local function rowOf(id)
    for i, entry in ipairs(StartMenu.ENTRIES) do if entry.id == id then return i end end
  end
  local function openRow(id)
    press("start")
    if not untilTrue(function() return top() == "start" end, 300) then return false end
    local row = rowOf(id)
    if not row then return false end
    StartMenu.cursor = row
    press("a")
    return true
  end
  local function leave()
    for _ = 1, 10 do
      if not Stack.top() then break end
      press("b", 120)
    end
    U.wait(30)
    return Stack.top() == nil
  end
  local function assigned() return game.mods.modSave.adv_dexnav.select == true end

  local function onSelect()
    press("select")
    check(Stack.top() == nil, "SELECT does nothing before it is assigned")
    Bag.add(session.bag, OLD_ROD, 1)
    session.registeredItem = OLD_ROD
    check(openRow("dexnav") and top() == LAYER, "it opens from START")
    press("select")
    check(assigned() and not session.registeredItem, "SELECT there takes the button from the item")
    shot("select")
    leave()
    press("select")
    check(top() == LAYER and assigned(), "SELECT on the map opens it, and does not take it off")
    press("b")
    check(Stack.top() == nil, "B goes back to the map")
    session.registeredItem = OLD_ROD
    press("select", 30)
    check(top() ~= LAYER, "an item registered later has the button")
    -- The rod's own message, or the fishing.
    for _ = 1, 20 do if Runtime.uiBusy() or Field.locked then press("b", 60) end end
    session.registeredItem = nil
    exports.setOption("dexnav", "off")
    press("select")
    check(Stack.top() == nil, "DEXNAV on OFF: SELECT does nothing")
    exports.setOption("dexnav", "on")
    press("select")
    press("select")
    check(top() == LAYER and not assigned(), "SELECT there takes it off")
    press("b")
    press("select")
    check(Stack.top() == nil, "and SELECT does nothing again")
  end

  -- Down `count` rows of the PokeNav, and A.
  local function choose(count)
    for _ = 1, count do press("down", 40) end
    press("a", 60)
  end
  local function openPokeNav()
    openRow("pokenav")
    U.wait(260)
    return Stack.has(EMERALD and "rse_pokenav" or "rs_pokenav")
  end

  local function call()
    press("a")
    press("a")
    check(untilTrue(function() return Battle.isActive() end, 600), "a call from the PokeNav starts the battle")
    check(not Stack.has("start") and not Stack.has("rse_pokenav") and not Stack.has("rs_pokenav"), "with it closed")
    Bridge.finishPending("run")
    untilTrue(function() return not Battle.isActive() end)
    U.wait(80)
  end

  local function pokeNav()
    setFlag("FLAG_SYS_POKENAV_GET")
    press("start")
    check(rowOf("pokenav") and not rowOf("dexnav"), "with the PokeNav, START has no DEXNAV row")
    leave()
    check(openPokeNav(), "the PokeNav opens")
    -- Emerald's without MATCH CALL; Ruby and Sapphire's hides RIBBONS.
    choose(EMERALD and 2 or 3)
    check(top() == LAYER, "DEXNAV opens in the short menu")
    press("b")
    shot("short")
    check(leave(), "and it all closes")
    setFlag("FLAG_ADDED_MATCH_CALL_TO_POKENAV")
    setFlag("FLAG_SYS_RIBBON_GET")
    openPokeNav()
    choose(4)
    check(top() == LAYER, "and in the long one")
    press("b")
    shot("long")
    press("down", 40)
    press("a", 200)
    check(not Stack.has("rse_pokenav") and not Stack.has("rs_pokenav"), "SWITCH OFF is still the last")
    leave()
    openPokeNav()
    choose(4)
    call()
    exports.setOption("dexnav", "off")
    openPokeNav()
    shot("off")
    choose(4)
    local function closed() return not Stack.has("rse_pokenav") and not Stack.has("rs_pokenav") end
    check(top() ~= LAYER and untilTrue(closed), "DEXNAV on OFF: the fifth is SWITCH OFF")
    exports.setOption("dexnav", "on")
    leave()
  end

  local function run()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boots") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    untilTrue(function() session = Runtime.getSession(); return session ~= nil end)
    untilTrue(function() return game.phase == "field" end)
    exports = game.mods.exports.adv_dexnav
    Warp.request(Runtime._mod, game, ROUTE, 8, 8, "down", {})
    untilTrue(function() return Map.current == ROUTE and not Warp.isBusy() end)
    U.wait(200)
    setFlag("FLAG_SYS_POKEDEX_GET")
    setFlag("FLAG_SYS_POKEMON_GET")
    require("src.core.game3.party").giveMon(session, SQUIRTLE, 50)
    onSelect()
    if not KANTO then pokeNav() end
  end

  run()
  finish()
end
