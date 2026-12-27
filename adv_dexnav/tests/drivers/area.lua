-- Driver: the DexNav in the real game (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_dexnav/tests/drivers/area.lua [<adv_day>]
--
-- Opens it from the START menu with the pad on several maps, walks the area
-- and the card, and compares what it says with thousands of the engine's own
-- encounters.  Prints PASS/FAIL lines, writes screenshots to SHOT_DIR and
-- quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
local EMERALD = VERSION == "emerald"
local PREFIX = KANTO and "FR_" or EMERALD and "EM_" or VERSION == "ruby" and "RU_" or "SA_"
local ROLLS = 20000

-- Maps with guests, a cave, a building and one with nothing wild, and what
-- their title and land read.
local MAPS = KANTO and {
  route = { "ROUTE_5", "ROUTE 5", "GRASS" }, long = "CERULEAN_CAVE_1F",
  cave = { "ROCK_TUNNEL_1F", "ROCK TUNNEL", "CAVE" }, building = { "POKEMON_TOWER_3F", nil, "INSIDE" },
  none = "PALLET_TOWN_PLAYERS_HOUSE_1F", house = "ROUTE_2_HOUSE",
} or {
  route = { "ROUTE119", "ROUTE 119", "GRASS" }, long = "SAFARI_ZONE_NORTHWEST",
  cave = { "GRANITE_CAVE_1F", "GRANITE CAVE", "CAVE" }, building = { "MT_PYRE_1F", nil, "INSIDE" },
  none = "LITTLEROOT_TOWN_BRENDANS_HOUSE_1F", house = "ROUTE119_WEATHER_INSTITUTE_1F",
}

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
  local Encounters = require("src.core.game3.encounters")
  local Dex = require("src.core.game3.dex")
  local Map = require("src.core.game3.map")
  local Stack = require("src.ui.game3.stack")
  local StartMenu = require("src.ui.game3.start_menu")
  local Warp = require("src.core.game3.warp")
  local session, exports, wild

  local function press(key, times)
    for _ = 1, times or 1 do U.tap(game, key); U.wait(4) end
  end
  local function shot(name) U.still(game, ("%s/%s-dexnav-%s.png"):format(SHOTS, VERSION, name)) end
  local function setFlag(name)
    local id = Flags.active(session).IDS[name]
    if id then Flags.setFlag(Space.getStore(), nil, id, true) end
  end
  local function goTo(name)
    Warp.request(Runtime._mod, game, PREFIX .. name, 8, 8, "down", {})
    local there = untilTrue(function() return Map.current == PREFIX .. name and not Warp.isBusy() end)
    U.wait(200)
    return there
  end
  local function layer() local top = Stack.top(); return top and top.id end
  local function screen() return Stack.top().mod end

  local function rowOf(id)
    for i, entry in ipairs(StartMenu.ENTRIES) do if entry.id == id then return i end end
  end
  local function openStart()
    press("start")
    return untilTrue(function() return layer() == "start" end, 200)
  end
  -- START, down to its row, A.
  local function openNav()
    if not openStart() then return check(false, "the START menu opens") end
    local row = rowOf("dexnav")
    if not row then return check(false, "the row is there") end
    while StartMenu.cursor ~= row do press("down") end
    press("a")
    return layer() == "adv_dexnav"
  end
  local function leave()
    for _ = 1, 4 do if Stack.top() then press("b") end end
    return Stack.top() == nil
  end

  local function menuRow()
    openStart()
    check(not rowOf("dexnav"), "no Pokedex: no DEXNAV row")
    leave()
    for _, what in ipairs({ "POKEDEX", "POKEMON" }) do setFlag("FLAG_SYS_" .. what .. "_GET") end
    exports.setOption("dexnav", "off")
    openStart()
    check(not rowOf("dexnav"), "DEXNAV on OFF: no row")
    leave()
    exports.setOption("dexnav", "on")
    openStart()
    check(rowOf("dexnav") == rowOf("pokedex") + 1, "with the Pokedex: the row after it")
    while StartMenu.cursor ~= #StartMenu.ENTRIES do press("down") end
    shot("menu-foot")
    press("down")
    shot("menu")
    leave()
  end

  -- Some species caught and some seen, so every look is on screen.
  local function markSome(view)
    for i, line in ipairs(view.cursor.lines) do
      for j, row in ipairs(line.cells) do
        if (i + j) % 3 == 0 then Dex.setCaught(session.dex, row.species) end
        if (i + j) % 3 == 1 then Dex.setSeen(session.dex, row.species) end
      end
    end
  end

  -- Every species' share of the engine's own grass encounters there, now.
  local function matchesTheWild(ways, name)
    local count, total, worst = {}, 0, 0
    session.repelSteps = 0
    for _ = 1, ROLLS do
      local met = Encounters.rollSweetScent(Map.current, "land")
      if met then count[met.species], total = (count[met.species] or 0) + 1, total + 1 end
    end
    for _, row in ipairs(ways[1].rows) do
      worst = math.max(worst, math.abs(row.share - 100 * (count[row.species] or 0) / math.max(total, 1)))
      count[row.species] = nil
    end
    check(total > 0 and next(count) == nil and worst < 2,
      ("%s: %d encounters match its shares (worst %.1f)"):format(name, total, worst))
  end

  -- TIME OF DAY: by Advance Day when its folder is given, else Hoenn's clock.
  local function setHour(hour)
    local day = game.mods.exports.adv_day
    if day then day.setTime(hour) end
    if day or KANTO then return day ~= nil end
    require("src.core.game3.rtc").calcLocalTimeOffset(session, 0, hour, 0, 0)
    return true
  end

  -- SELECT: the other half of the day, which must be what the wild has then.
  local function lookAhead(view, hour, side)
    local before = view.ways
    press("select")
    if not view.now then return check(view.ways == before, "no clock: SELECT does nothing") end
    check(view.hour ~= side and view.now == side, "SELECT shows the other half of the day")
    shot(side .. "-other")
    setHour((hour + 12) % 24)
    matchesTheWild(view.ways, view.hour .. " seen from the " .. side)
    setHour(hour)
    press("select")
    check(view.hour == side, "and SELECT again goes back")
  end

  local function byTheHour()
    for hour, side in pairs({ [12] = "day", [22] = "night" }) do
      local clock = setHour(hour)
      openNav()
      local view, sides = screen().view, {}
      check(view.hour == (clock and side or nil), ("at %d:00 its header says %s"):format(hour, tostring(view.hour)))
      for _, row in ipairs(view.ways[1].rows) do if row.side then sides[row.side] = true end end
      check((sides.day and sides.night or false) == clock, "its Pokemon have their marks, with a clock")
      matchesTheWild(view.ways, side)
      shot(side)
      lookAhead(view, hour, side)
      local first = view.ways[1].rows[1]
      check(not clock or first.side == side or not first.side, "the first one is of the hour")
      press("a")
      shot(side .. "-card")
      press("b")
      leave()
    end
  end

  local function area(place, name)
    if not check(goTo(place[1]) and openNav(), name .. ": opens on " .. place[1]) then return end
    local view = screen().view
    markSome(view)
    leave()
    openNav()
    view = screen().view
    check(not place[2] or view.title == place[2], name .. ": the title is " .. view.title)
    check(view.ways[1].label == place[3], name .. ": its land is " .. view.ways[1].label)
    for _, way in ipairs(view.ways) do
      local sum = 0
      for _, row in ipairs(way.rows) do sum = sum + row.share end
      check(math.abs(sum - 100) < 0.01, ("%s: %s adds up to 100 with %d"):format(name, way.label, #way.rows))
    end
    shot(name)
    return view
  end

  local function card(view)
    press("right")
    local _, row = view.cursor:at()
    press("a")
    check(screen().card, "A opens the card")
    shot("card")
    press("right")
    check(select(2, view.cursor:at()) ~= row, "right goes to the next one")
    shot("card-next")
    press("b")
    check(layer() == "adv_dexnav" and not screen().card, "B goes back to the area")
    for _, line in ipairs(view.cursor.lines) do
      for _, cell in ipairs(line.cells) do
        if cell.guest and view.state(cell.species) == "caught" then
          while select(2, view.cursor:at()) ~= cell do press("right") end
          press("a")
          shot("card-guest")
          press("b")
          return
        end
      end
    end
  end

  local function long()
    wild.setOption("wild", "national")
    if not check(goTo(MAPS.long) and openNav(), "NATIONAL: opens on " .. MAPS.long) then return end
    local view = screen().view
    shot("national")
    press("up")
    check(view.cursor.line == #view.cursor.lines, "up from the first line is the last")
    shot("national-foot")
    check(leave(), "B leaves it and the menu")
  end

  local function noGuests()
    if wild then wild.setOption("wild", "game") end
    goTo(MAPS.route[1])
    openNav()
    local guests = 0
    for _, way in ipairs(screen().view.ways) do
      for _, row in ipairs(way.rows) do if row.guest then guests = guests + 1 end end
    end
    check(guests == 0, (wild and "WILD on GAME" or "without Advance Wild") .. ": no guests")
    matchesTheWild(screen().view.ways, "GAME")
    check(wild or screen().view.hour == nil, "no hour without Advance Wild")
    leave()
  end

  local function nothingWild()
    if not check(goTo(MAPS.none) and openNav(), "opens where nothing is wild") then return end
    for _, key in ipairs({ "a", "up", "down", "left", "right" }) do press(key) end
    check(screen().view.all == 0 and not screen().card, "and the pad does nothing there")
    shot("none")
    check(leave(), "and it closes")
    if not check(goTo(MAPS.house) and openNav(), "opens in a route's building") then return end
    check(screen().view.all == 0, "which has none of the route's")
    leave()
  end

  local function run()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boots") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    untilTrue(function() session = Runtime.getSession(); return session ~= nil end)
    untilTrue(function() return game.phase == "field" end)
    exports, wild = game.mods.exports.adv_dexnav, game.mods.exports.adv_wild
    goTo(MAPS.route[1])
    menuRow()
    -- Alone: only what needs no guests.
    if not wild then
      noGuests()
      return nothingWild()
    end
    local view = area(MAPS.route, "route")
    if view then
      matchesTheWild(view.ways, "REGION")
      card(view)
      leave()
      byTheHour()
    end
    for _, name in ipairs({ "cave", "building" }) do area(MAPS[name], name); leave() end
    long()
    noGuests()
    nothingWild()
  end

  run()
  finish()
end
