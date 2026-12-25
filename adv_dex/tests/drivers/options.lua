-- Driver: the ADVANCE DEX page in the real OPTIONS screen, and its values
-- kept in the save (tools/driver.sh).  Two runs, a fresh process each:
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_dex/tests/drivers/options.lua
--   ADV_PHASE=2 VERSION=... tools/driver.sh adv_dex/tests/drivers/options.lua
--
-- Phase 1 starts a new game, opens the page, checks the rows and their
-- defaults, sets WILD to NATIONAL, SHINY ODDS to 1/256 and DEXNAV CHAIN to
-- OFF with the pad, closes and saves.  Phase 2 continues that save and
-- checks those values.  Screenshots go to SHOT_DIR.  Prints PASS/FAIL
-- lines and quits with the count.
local PHASE = os.getenv("ADV_PHASE") or "1"
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
-- Kanto has no clock without Advance Day.
local CLOCK = (VERSION == "firered" or VERSION == "leafgreen") and "NO CLOCK" or "ON"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"

return function(game)
  local fails, checks = 0, 0
  local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print((cond and "PASS " or "FAIL ") .. VERSION .. " phase " .. PHASE .. ": " .. msg)
    return cond
  end
  local function finish()
    print(("%s phase %s: %d/%d checks passed"):format(VERSION, PHASE, checks - fails, checks))
    love.event.quit(fails == 0 and 0 or 1)
  end
  local U = require("tests.drivers.util")
  local function wait(n) U.wait(n or 1) end
  local function press(key) U.tap(game, key); U.wait(3) end
  local function shot(name)
    wait(3)
    U.shot(game, SHOTS .. "/" .. VERSION .. "-" .. name .. ".png")
    wait(2)
  end
  local function untilTrue(fn, limit)
    for _ = 1, limit or 1500 do
      if fn() then return true end
      wait(1)
    end
    return false
  end

  local ok, err = xpcall(function()
    local Runtime = require("src.core.game3.runtime")
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end

    local mods = game.mods
    local exports = mods and mods.exports and mods.exports.adv_dex
    if not check(exports ~= nil and exports.option ~= nil, "adv_dex loaded, exports reachable") then return end

    if PHASE == "2" then
      game:_handleBootAction({ action = "continue" })
    else
      game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    end
    if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end),
      "field reached") then return end
    wait(120)
    local Message = require("src.ui.game3.message")
    for _ = 1, 120 do
      if Message.isOpen and Message.isOpen() then press("b") else wait(1) end
    end

    -- The OPTIONS screen of this game (Emerald's, Ruby and Sapphire's or FireRed's).
    local session = Runtime.getSession()
    local Option = require("src.ui.game3.screens").get("option", session)
    Option.show({ session = session, game = game })
    wait(60)
    local function pages()
      local rse = package.loaded["src.ui.game3.rse.option_menu"]
      if rse and rse._st and rse._st.pages then return rse._st.pages end
      local rs = package.loaded["src.ui.game3.rs.option_menu"]
      if rs then return rs._pages end
      local frlg = package.loaded["src.ui.game3.option_menu"]
      return frlg and frlg._pages
    end
    local function page() local p = pages(); return p and p[#p] end
    if not check(page() ~= nil, "OPTIONS open") then return end
    local top = page()
    local at, battleAt
    for i, row in ipairs(top.rows) do
      if row.id == "group.adv_dex" then at = i end
      if row.id == "group.battle" then battleAt = i end
    end
    if not check(at ~= nil and at == (battleAt or 0) + 1, "ADVANCE DEX row right after BATTLE OPTIONS") then return end
    check(top.rows[at].value({ game = game }) == "8 OPTIONS", "row shows 8 OPTIONS")
    for _ = 1, 40 do
      if top.index == at then break end
      press(top.index < at and "down" or "up")
    end
    check(top.index == at, "cursor on ADVANCE DEX")
    shot("phase" .. PHASE .. "-1-top")
    press("a")
    wait(6)
    local p = page()
    if not check(p ~= top and #p.rows == 8, "A opens a page of eight rows") then return end
    local function shown()
      local out = {}
      for _, row in ipairs(p.rows) do out[#out + 1] = row.label .. "=" .. row.value({ game = game }) end
      return table.concat(out, ",")
    end
    local fresh = "WILD=REGION,TIME OF DAY=" .. CLOCK
      .. ",TRADE EVOS=ON,SHINY ODDS=1/512,DEXNAV=ON,DEXNAV CALL=ON,DEXNAV CHAIN=ON,"
      .. "DEX STYLE=DEVICE"
    local changed = "WILD=NATIONAL,TIME OF DAY=" .. CLOCK
      .. ",TRADE EVOS=ON,SHINY ODDS=1/256,DEXNAV=ON,DEXNAV CALL=ON,DEXNAV CHAIN=OFF,"
      .. "DEX STYLE=DEVICE"
    check(shown() == (PHASE == "2" and changed or fresh), "values shown: " .. shown())
    shot("phase" .. PHASE .. "-2-page")
    if PHASE == "2" then return end

    press("right")
    for _ = 1, 3 do press("down") end
    press("right")
    for _ = 1, 3 do press("down") end
    press("left")
    check(shown() == changed, "changed with the pad: " .. shown())
    check(mods.exports.adv_wild.option("wild") == "national", "the export answers NATIONAL")
    shot("phase1-3-changed")
    press("b")
    press("b")
    untilTrue(function() return not Option.isOpen() end, 120)
    check(not Option.isOpen(), "B closes OPTIONS")
    check(game:saveGame() ~= false, "game saved")
    wait(30)
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  finish()
end
