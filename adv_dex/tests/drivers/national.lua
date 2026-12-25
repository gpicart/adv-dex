-- Driver: the National Pokedex with WILD on NATIONAL, and the evolution items
-- on sale, in the real game (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_dex/tests/drivers/national.lua
--
-- Prints PASS/FAIL lines, writes screenshots to SHOT_DIR and quits with the
-- number of failures as the exit code.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
local VITAMINS = { 64, 67, 65, 70, 66, 63 }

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
  local Dex = require("src.core.game3.dex")
  local Evolution = require("src.core.game3.evolution")
  local PokedexData = require("src.core.game3.pokedex_data")
  local id = Pokemon.speciesFromName
  local session, exports
  -- A species outside the regional Pokedex.
  local FOREIGN = KANTO and "SENTRET" or "PIDGEY"

  local function shot(name)
    U.shot(game, ("%s/%s-%s.png"):format(SHOTS, VERSION, name))
    U.wait(2)
  end
  local function closeAll()
    for _ = 1, 8 do U.tap(game, "b"); U.wait(60) end
  end

  local function hoennDex(wild)
    local Pokedex = require("src.ui.game3.rse.pokedex")
    Pokedex.show(session.dex, { session = session })
    U.wait(120)
    local view = Pokedex.active()
    check((view.nationalEnabled == true) == (wild == "national"), wild .. ": the Pokedex's own kind")
    if wild == "national" then
      check(view.ownCount == 2, "both species counted: " .. tostring(view.ownCount))
      shot("dex")
    end
    closeAll()
    check(Pokedex.active() == nil, wild .. ": the Pokedex closes")
  end

  local function kantoDex(wild)
    local Pokedex = require("src.ui.game3.pokedex")
    Pokedex.show(session.dex, { session = session })
    U.wait(120)
    local national = false
    for _, row in ipairs(Pokedex.MODES) do national = national or row.id == "numerical_national" end
    check(national == (wild == "national"), wild .. ": the Pokedex's own menu")
    if national then shot("dex") end
    closeAll()
    check(not Pokedex.isOpen(), wild .. ": the Pokedex closes")
  end

  local function pokedex(wild)
    exports.setOption("wild", wild)
    if KANTO then kantoDex(wild) else hoennDex(wild) end
    local number = require("src.ui.game3.summary_menu").dexNumber(id(FOREIGN), session)
    check((number ~= nil and number == Pokemon.national(id(FOREIGN))) == (wild == "national"),
      wild .. ": the summary's number is " .. tostring(number))
    check(not PokedexData.isNationalUnlocked(session, session.dex) and not Dex.nationalEnabled(session),
      wild .. ": the game's flag stays off")
    check(Evolution.nationalAllows(id("CROBAT"), session) == (wild == "national" or not KANTO),
      wild .. ": Golbat into Crobat")
  end

  local function vitaminList()
    local Marts = require("src.core.game3.marts")
    Marts.ensure()
    for key, entry in pairs(Marts._byKey) do
      local sold = {}
      for _, item in ipairs(entry.items) do sold[item] = true end
      local all = #entry.items == #VITAMINS
      for _, item in ipairs(VITAMINS) do all = all and sold[item] end
      if all then return Marts, key end
    end
  end

  local function shop()
    local Marts, key = vitaminList()
    if not check(key ~= nil, "the vitamins' clerk") then return end
    local items = Marts.itemsFor(key)
    check(#items == (KANTO and 14 or 18), "sells " .. #items .. " items")
    local Data, unpriced = require("src.core.game3.items_data"), 0
    for _, item in ipairs(items) do
      local info = Data.info(item)
      if not info or (tonumber(info.price) or 0) < 1 then unpriced = unpriced + 1 end
    end
    check(unpriced == 0, "every one has a price")
    session.money = 99999
    local Shop = require("src.ui.game3.shop_menu")
    Shop.show({ items = items, session = session })
    U.wait(90)
    U.tap(game, "a")
    U.wait(120)
    for _ = 1, 9 do U.tap(game, "down"); U.wait(20) end
    shot("shop")
    closeAll()
    game.mods.exports.adv_evos.setOption("tradeEvos", "off")
    check(#Marts.itemsFor(key) == #VITAMINS, "TRADE EVOS off: the game's list")
    game.mods.exports.adv_evos.setOption("tradeEvos", "on")
  end

  local ok, err = xpcall(function()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end),
      "field reached") then return end
    U.wait(120)
    session, exports = Runtime.getSession(), game.mods.exports.adv_dex
    for _, name in ipairs({ FOREIGN, KANTO and "PIDGEY" or "TREECKO" }) do
      Dex.setSeen(session.dex, id(name))
      Dex.setCaught(session.dex, id(name))
    end
    -- The game's own Pokedex is the one looked at here (pokedex.lua, ours).
    exports.setOption("dexStyle", "game")
    pokedex("national")
    pokedex("region")
    shop()
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  finish()
end
