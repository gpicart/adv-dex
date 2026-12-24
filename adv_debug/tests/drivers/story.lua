-- Driver: Story and Clock in the real game (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_debug/tests/drivers/story.lua
--
-- Starts a new game and, with the pad, sets every mark of Story and the
-- clock; saves, starts the game again and reads them back; and tries what
-- they open: Navel Rock's ferry in Kanto, Shoal Cave's tide and Eevee's two
-- evolutions in Hoenn.  Screenshots go to SHOT_DIR.  Prints PASS/FAIL lines
-- and quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local HOENN = VERSION == "emerald" or VERSION == "ruby" or VERSION == "sapphire"
local TICKETS = { emerald = 4, ruby = 1, sapphire = 1, firered = 2, leafgreen = 2 }
local EEVEE, ESPEON, UMBREON = 133, 196, 197

local U = require("tests.drivers.util")
local Runtime = require("src.core.game3.runtime")
local Map = require("src.core.game3.map")
local Warp = require("src.core.game3.warp")

return function(game)
  local fails, checks = 0, 0
  local debug, menu, marks
  local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print((cond and "PASS " or "FAIL ") .. VERSION .. ": " .. msg)
    return cond
  end
  local function press(key) U.tap(game, key); U.wait(4) end
  local function shot(name)
    U.wait(3)
    U.shot(game, SHOTS .. "/" .. VERSION .. "-" .. name .. ".png")
    U.wait(2)
  end
  local function untilTrue(fn, limit)
    for _ = 1, limit or 1500 do
      if fn() then return true end
      U.wait(1)
    end
    return false
  end

  local function enter(action)
    assert(untilTrue(function() return game.phase == "boot" and game.boot end), "boot not reached")
    debug = assert(game.mods.exports.adv_debug, "adv_debug is not loaded")
    menu, marks = debug.menu, debug.story.marks
    game:_handleBootAction(action)
    assert(untilTrue(function() return Runtime.getSession() and game.phase == "field" end), "field not reached")
    U.wait(120)
  end

  local function row(label)
    for i, r in ipairs(menu:top().rows) do if r.label == label then return r, i end end
  end
  local function choose(label)
    local page = menu:top()
    for _ = 1, #page.rows do
      if page.rows[page.index].label == label then break end
      press("down")
    end
    if not check(page.rows[page.index].label == label, "the pad reaches " .. label) then return end
    press("a")
    check(menu:top().noteColour ~= "red", label .. " does not fail " .. tostring(menu:top().note))
  end
  local function value(label) return (row(label) or {}).value end

  local function badges()
    choose("Badges")
    choose("All of them")
    check(value("All of them") == "8 of 8", "the eight badges")
    press("down")
    press("a")
    check(value("All of them") == "7 of 8", "one badge less")
    shot("badges")
    press("b")
  end
  local function tickets()
    choose("Event tickets")
    for i = 1, #menu:top().rows do choose(menu:top().rows[i].label) end
    shot("tickets")
    press("b")
    check(value("Event tickets") == TICKETS[VERSION] .. " of " .. TICKETS[VERSION], "every ticket of this game")
  end
  local function pokedex()
    choose("Caught in the Pokedex")
    choose("The region's")
    shot("caught")
    press("b")
    choose("Seen in the Pokedex")
    choose("All")
    press("b")
    check(value("Seen in the Pokedex") == "386 of 386", "386 seen")
    check(value("Caught in the Pokedex") == (HOENN and "202 of 386" or "151 of 386"), "the region's caught")
  end
  local function trainers()
    choose("Trainers beaten")
    check(#menu:top().rows > 1, "the map's trainers are listed")
    choose(menu:top().rows[2].label)
    choose(menu:top().rows[3].label)
    check(value("Reset every trainer") == "2 beaten", "two trainers beaten")
    shot("trainers")
    choose("Reset every trainer")
    check(value("Reset every trainer") == "0 beaten", "and none")
    choose(menu:top().rows[2].label)
    press("b")
  end
  local function clock()
    if not HOENN then return check(row("Clock") == nil, "no clock here") end
    choose("Clock")
    choose("Hour")
    while menu:top().rows[1].value ~= "13" do press("up") end
    press("a")
    choose("Minute")
    while menu:top().rows[1].value ~= "30" do press("up") end
    press("a")
    check(value("Hour") == 13 and value("Minute") == 30, "half past one")
    shot("clock")
    press("b")
    check(value("Clock") == "13:30", "the menu says the hour")
  end

  local function checkMarks(when)
    local session = marks:session()
    check(marks:badgeCount() == 7 and marks:league() and marks:national() and marks:flag("FLAG_SYS_POKEDEX_GET"),
      when .. ": badges, League and both Pokedexes")
    for _, ticket in ipairs(marks:tickets()) do check(marks:hasTicket(ticket), when .. ": " .. ticket.label) end
    check(debug.story.dex:count(false) == 386 and debug.story.dex:count(true) == (HOENN and 202 or 151),
      when .. ": seen and caught")
    check(#debug.story.beaten:all() == 1, when .. ": one trainer beaten")
    if HOENN then
      local now = require("src.core.game3.rtc").calcLocalTime(session)
      check(now.hours == 13 and now.minutes >= 30, ("%s: the clock, %d:%d"):format(when, now.hours, now.minutes))
    end
  end

  local function go(id, x, y, facing)
    Warp.request(Runtime._mod, game, id, x, y, facing or "down")
    check(untilTrue(function() return Map.current == id and not Warp.isBusy() end), "at " .. id)
    U.wait(60)
  end
  local prefix
  local function story()
    menu:open()
    U.wait(5)
    shot("menu")
    choose("Story")
    shot("story-before")
    badges()
    choose("League won")
    choose("Has the Pokedex")
    choose("National Dex")
    tickets()
    pokedex()
    trainers()
    shot("story-after")
    press("b")
    clock()
    press("b")
    check(menu:top() == nil, "out of the menu")
  end
  local function saveAndContinue()
    checkMarks("set")
    check(game:saveGame() ~= false, "saves")
    game.softResetRequested = true
    assert(untilTrue(function() return game.phase ~= "field" end), "no soft reset")
    enter({ action = "continue" })
    checkMarks("loaded")
  end

  -- Vermilion's sailor looks at both tickets in four messages, then offers
  -- Navel Rock second.
  local function ferry()
    local people = require("src.core.game3.scripting.space").ensureBundle().events[prefix .. "VERMILION_CITY"].objects
    go(prefix .. "VERMILION_CITY", people[6].x, people[6].y - 1)
    press("a")
    U.wait(150)
    for i = 1, 14 do
      U.wait(200)
      if Map.current ~= prefix .. "VERMILION_CITY" then break end
      if i == 5 then press("down") end
      press("a")
    end
    check(untilTrue(function() return Map.current == prefix .. "NAVEL_ROCK_HARBOR" end, 3000),
      "the ferry sails to Navel Rock")
  end
  local function hoenn()
    local Clock = require("mods.adv_debug.src.Clock")
    local parts = { Runtime = Runtime, Rtc = require("src.core.game3.rtc") }
    local Evolution = require("src.core.game3.evolution")
    for hour, want in pairs({ [4] = UMBREON, [13] = ESPEON, [21] = ESPEON }) do
      Clock.set(parts, hour, 0)
      local eevee = { species = EEVEE, level = 20, friendship = 255, personality = 0 }
      local got = Evolution.levelTarget(eevee, Runtime.getSession())
      check(got == want, ("Eevee at %d:00 evolves into %s"):format(hour, tostring(got)))
      go(prefix .. "ROUTE102", 10, 10)
      go(prefix .. "SHOAL_CAVE_LOW_TIDE_ENTRANCE_ROOM", 20, 26)
      check(marks:flag("FLAG_SYS_SHOAL_TIDE") == Clock.highTide(hour), ("the tide at %d:00"):format(hour))
    end
  end

  local ok, err = xpcall(function()
    enter({ action = "new_game", name = "MAY", gender = 1 })
    prefix = Map.current:match("^%u+_")
    go(prefix .. (HOENN and "ROUTE102" or "ROUTE_3"), 10, 10)
    story()
    saveAndContinue()
    if HOENN then hoenn() else ferry() end
  end, function(e) return _G.debug.traceback(tostring(e), 2) end)
  if not ok then check(false, tostring(err)) end
  print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
