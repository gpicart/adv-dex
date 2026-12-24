-- What the debug menu's drivers share:
--   local D = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_debug/tests/drivers/lib.lua")(game)
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"

local U = require("tests.drivers.util")
local Runtime = require("src.core.game3.runtime")

return function(game)
  local D = { version = VERSION, fails = 0, checks = 0 }

  function D.check(cond, msg)
    D.checks = D.checks + 1
    if not cond then D.fails = D.fails + 1 end
    print((cond and "PASS " or "FAIL ") .. VERSION .. ": " .. msg)
    return cond
  end
  function D.equal(got, want, msg)
    return D.check(got == want, ("%s: %s, not %s"):format(msg, tostring(got), tostring(want)))
  end
  function D.press(key, times)
    for _ = 1, times or 1 do
      U.tap(game, key)
      U.wait(2)
    end
  end
  function D.shot(name)
    U.wait(3)
    U.shot(game, SHOTS .. "/" .. VERSION .. "-" .. name .. ".png")
    U.wait(2)
  end
  function D.untilTrue(fn, limit)
    for _ = 1, limit or 1500 do
      if fn() then return true end
      U.wait(1)
    end
    return false
  end
  function D.session() return Runtime.getSession() end

  -- Into the field with a new game, or the saved one; adv_debug's exports.
  function D.boot(continue)
    assert(D.untilTrue(function() return game.phase == "boot" and game.boot end), "boot not reached")
    D.exports = assert(game.mods.exports.adv_debug, "adv_debug is not loaded")
    D.menu = D.exports.menu
    game:_handleBootAction(continue and { action = "continue" } or { action = "new_game", name = "MAY", gender = 1 })
    assert(D.untilTrue(function() return D.session() and game.phase == "field" end), "field not reached")
    U.wait(120)
    local Message = require("src.ui.game3.message")
    for _ = 1, 120 do
      if Message.isOpen and Message.isOpen() then D.press("b") else U.wait(1) end
    end
    return D.exports
  end

  -- The pad to the row called `label`, and A unless `stay`.
  function D.choose(label, stay)
    local page = D.menu:top()
    for _ = 1, #page.rows do
      if page.rows[page.index].label == label then break end
      D.press("down")
    end
    D.check(page.rows[page.index] and page.rows[page.index].label == label, "the pad reaches " .. label)
    if not stay then D.press("a") end
  end
  function D.value(label)
    for _, row in ipairs(D.menu:top().rows) do if row.label == label then return row.value end end
  end

  function D.openMenu()
    local StartMenu = require("src.ui.game3.start_menu")
    D.press("start")
    U.wait(30)
    for _ = 1, #StartMenu.ENTRIES do
      if StartMenu.cursor == #StartMenu.ENTRIES then break end
      D.press("down")
    end
    D.press("a")
    U.wait(20)
    return D.check(D.menu:top() ~= nil, "START's last row opens DEBUG")
  end

  -- Runs the driver's `body` and quits with the count.
  function D.run(body)
    local ok, err = xpcall(body, function(e) return debug.traceback(tostring(e), 2) end)
    if not ok then D.check(false, tostring(err)) end
    print(("%s: %d/%d checks passed"):format(VERSION, D.checks - D.fails, D.checks))
    love.event.quit(D.fails == 0 and 0 or 1)
  end
  return D
end
