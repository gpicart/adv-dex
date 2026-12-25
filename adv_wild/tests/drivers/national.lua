-- Driver: the National Pokedex with WILD on NATIONAL, in the real game
-- (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_wild/tests/drivers/national.lua
--
-- Prints PASS/FAIL lines, writes screenshots to SHOT_DIR and quits with the
-- number of failures as the exit code.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"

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

  local ok, err = xpcall(function()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end),
      "field reached") then return end
    U.wait(120)
    session, exports = Runtime.getSession(), game.mods.exports.adv_wild
    for _, name in ipairs({ FOREIGN, KANTO and "PIDGEY" or "TREECKO" }) do
      Dex.setSeen(session.dex, id(name))
      Dex.setCaught(session.dex, id(name))
    end
    -- The game's own Pokedex is the one looked at here (pokedex.lua, ours).
    local pokedexMod = game.mods.exports.adv_pokedex
    if pokedexMod then pokedexMod.setOption("dexStyle", "game") end
    pokedex("national")
    pokedex("region")
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  finish()
end
