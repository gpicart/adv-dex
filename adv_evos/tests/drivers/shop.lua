-- Driver: the evolution items on sale, in the real game (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_evos/tests/drivers/shop.lua
--
-- Prints PASS/FAIL lines, writes a screenshot to SHOT_DIR and quits with the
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
  local U = require("tests.drivers.util")
  local Runtime = require("src.core.game3.runtime")
  local session
  local function untilTrue(fn, limit)
    for _ = 1, limit or 1500 do
      if fn() then return true end
      U.wait(1)
    end
    return false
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
    U.still(game, ("%s/%s-shop.png"):format(SHOTS, VERSION))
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
    session = Runtime.getSession()
    shop()
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
