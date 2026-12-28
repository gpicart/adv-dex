-- Driver: the Pokedex's models won in the real game (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen [ADV_PHASE=2|3] \
--     tools/driver.sh adv_pokedex/tests/drivers/models.lua
--
-- Every leader's script gives nothing until the fourth badge; that one gives
-- the notebook, after the badge and the TM.  The item used from the bag, the
-- notebook with the pad; on phase 2, the professor for a save that had the
-- badges; and on phase 3, the dark one from the eighth leader, its text on A.
-- Prints PASS/FAIL lines, writes screenshots to SHOT_DIR and quits with the
-- count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
local PREFIX = KANTO and "FR_" or ({ emerald = "EM_", ruby = "RU_", sapphire = "SA_" })[VERSION]
local LAB = KANTO and { "OAKS_LAB", 6, 4 } or { "LITTLEROOT_TOWN_PROFESSOR_BIRCHS_LAB", 6, 5 }
local GYM = KANTO and "CELADON_CITY_GYM" or "LAVARIDGE_TOWN_GYM_1F"
local NOTEBOOK, DARK, CASE = 900, 901, 902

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
  local Bag = require("src.core.game3.bag")
  local Flags = require("src.core.game3.scripting.flags")
  local ItemUse = require("src.core.game3.item_use")
  local Map = require("src.core.game3.map")
  local Runtime = require("src.core.game3.runtime")
  local Screens = require("src.ui.game3.screens")
  local Space = require("src.core.game3.scripting.space")
  local Stack = require("src.ui.game3.stack")
  local Warp = require("src.core.game3.warp")
  local session, dex

  local function press(key) U.tap(game, key); U.wait(4) end
  local function shot(name) U.still(game, ("%s/%s-models-%s.png"):format(SHOTS, VERSION, name)) end
  local function has(item) return Bag.has(session.bag, item or NOTEBOOK, 1) end
  local function badges(count)
    for i = 1, 8 do
      Flags.setFlag(Space.getStore(), nil, Flags.active().IDS[("FLAG_BADGE%02d_GET"):format(i)], i <= count)
    end
  end
  local function goTo(name, x, y)
    Warp.request(Runtime._mod, game, PREFIX .. name, x, y, "up", {})
    U.wait(5)
    check(untilTrue(function() return Map.current == PREFIX .. name and not Warp.isBusy() end), "goes to " .. name)
    U.wait(60)
  end
  -- A until whoever is talking is done; a picture as the item is given.
  local function listen(name)
    local seen, case = false, has(CASE)
    untilTrue(function()
      if name and not seen and (has() or has(DARK)) then
        seen = true
        U.wait(30)
        shot(name)
      end
      if name and not case and has(CASE) then
        case = true
        U.wait(60)
        shot(name .. "-case")
      end
      if not Space.getVm():isRunning() then return true end
      U.tap(game, "a")
      U.wait(3)
      return false
    end, 1000)
    check(not Space.getVm():isRunning(), "the talk ends")
  end
  -- The scripts that set badge `n`.
  local function badgeScript(n)
    local flag = Flags.active().IDS[("FLAG_BADGE%02d_GET"):format(n)]
    for key, rows in pairs(Space.bundle.scripts) do
      for _, row in ipairs(rows) do
        if row.op == "setflag" and row.flag == flag then return key end
      end
    end
  end

  local function leaders()
    local calls = 0
    for _, rows in pairs(Space.bundle.scripts) do
      for _, row in ipairs(rows) do
        if tostring(row.target):find("^adv_pokedex:models:%a+:leader%d$") then calls = calls + 1 end
      end
    end
    check(calls >= 7, "the leaders have it: " .. calls)
    badges(2)
    goTo(GYM, 5, 14)
    Space.startScript(badgeScript(3))
    listen()
    check(Flags.countBadges(Space.getStore()) == 3 and not has(), "the third badge gives nothing")
    goTo(LAB[1], LAB[2], LAB[3] + 3)
    goTo(GYM, 5, 14)
    Space.startScript(badgeScript(4))
    listen("leader")
    check(Flags.countBadges(Space.getStore()) == 4 and has(), "the fourth gives the NOTEBOOK")
    check(has(CASE), "and the DEX CASE")
  end

  local function using()
    check(dex.option("dexStyle") == "device", "nothing changes until it is used")
    local ok, _, text = ItemUse.useField(session, session.bag, NOTEBOOK)
    check(ok and dex.option("dexStyle") == "notebook" and has(), "used, and kept: " .. tostring(text))
    Screens.get("pokedex", session).show(session.dex, { session = session })
    U.wait(5)
    check(Stack.top().mod.roster.columns == 5, "the Pokedex is the notebook")
    press("down")
    check(Stack.top().mod.roster.at == 6, "DOWN goes one line of five")
    Stack.clear()
    ItemUse.useField(session, session.bag, NOTEBOOK)
    check(dex.option("dexStyle") == "notebook", "used again: still the notebook")
    ItemUse.useField(session, session.bag, CASE)
    check(dex.option("dexStyle") == "device", "the DEX CASE: the device")
    -- A save from before the DEX CASE.
    Bag.remove(session.bag, CASE, 1)
    goTo(LAB[1], LAB[2], LAB[3] + 3)
    check(has(CASE), "a save with the NOTEBOOK gets it on the next map")
  end

  local function bagScreen()
    local BagMenu = Screens.get("bag", session)
    BagMenu.show(session, { session = session })
    U.wait(60)
    for _ = 1, 5 do
      if BagMenu.currentPocket() == "KEY_ITEMS" then break end
      press("right")
      U.wait(40)
    end
    check(BagMenu.currentPocket() == "KEY_ITEMS", "it is a key item")
    -- After FireRed's TM CASE.
    if KANTO then press("down") end
    shot("bag")
    press("a")
    U.wait(10)
    press("a")
    U.wait(30)
    check(dex.option("dexStyle") == "notebook", "USE in the bag")
    shot("used")
    Stack.clear()
  end

  -- A save that had the badges before the mod.
  local function professor()
    badges(4)
    -- A new game has them out of the lab.
    Flags.setFlag(Space.getStore(), nil, KANTO and 43 or 721, false)
    goTo(LAB[1], LAB[2], LAB[3])
    Screens.get("pokedex", session).show(session.dex, { session = session })
    U.wait(5)
    check(Stack.top().mod.news ~= nil, "the Pokedex tells: " .. tostring(Stack.top().mod.news))
    shot("news")
    press("a")
    check(not Stack.top().mod.news and not Stack.top().mod.entry, "A: read")
    Stack.clear()
    U.wait(10)
    press("a")
    listen("professor")
    check(has(), "the professor gives it")
    press("a")
    U.wait(20)
    shot("own-talk")
  end

  local function dark()
    badges(7)
    goTo(GYM, 5, 14)
    Space.startScript(badgeScript(8))
    listen("eighth")
    check(has(DARK) and has(), "the eighth leader gives the dark one, and the notebook nobody gave before")
    ItemUse.useField(session, session.bag, DARK)
    check(dex.option("dexStyle") == "dark", "used: DARK")
    local Dex = require("src.core.game3.dex")
    local species = KANTO and 1 or require("src.core.game3.pokemon").speciesFromName("TREECKO")
    Dex.setSeen(session.dex, species)
    Dex.setCaught(session.dex, species)
    Screens.get("pokedex", session).show(session.dex, { session = session })
    U.wait(5)
    local screen = Stack.top().mod
    if screen.news then press("a") end
    press("down")
    check(screen.roster.at == 5, "DOWN goes one line of four")
    press("up")
    press("a")
    check(untilTrue(function() return screen.entry and not screen.swipe end, 200), "its entry")
    press("a")
    check(screen.entry.view.reading, "A: the text")
    shot("dark")
    press("a")
    check(not screen.entry.view.reading, "A: the whole picture")
    for _ = 1, 4 do press("right"); check(screen.entry.view.page() ~= nil, screen.entry.view.tab) end
    Stack.clear()
  end

  local function run()
    untilTrue(function() return game.phase == "boot" and game.boot end)
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end), "a new game") then
      return
    end
    U.wait(60)
    session, dex = Runtime.getSession(), game.mods.exports.adv_pokedex
    if os.getenv("ADV_PHASE") == "2" then return professor() end
    if os.getenv("ADV_PHASE") == "3" then return dark() end
    leaders()
    using()
    bagScreen()
  end
  local ok, err = xpcall(run, debug.traceback)
  if not ok then check(false, tostring(err)) end
  finish()
end
