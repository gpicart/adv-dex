-- Driver: the debug menu in the real game (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_debug/tests/drivers/debug.lua
--
-- Starts a new game and saves it, opens DEBUG from START with the pad, heals
-- a hurt party, warps with the pad to a town, flips the switches and walks
-- into a wall with the switch off and on.  Then it finds a landing for every map
-- of the game and warps to one in every ADV_EVERY (default 20).  Screenshots
-- go to SHOT_DIR.  Prints PASS/FAIL lines and quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local EVERY = tonumber(os.getenv("ADV_EVERY") or "20")
local LEAD = 252
-- Maps the game draws anew on entering, start included.
local DRAWN = { EM_BATTLE_FRONTIER_BATTLE_PYRAMID_FLOOR = true }

local U = require("tests.drivers.util")
local Runtime = require("src.core.game3.runtime")
local Map = require("src.core.game3.map")
local Player = require("src.core.game3.player")
local Party = require("src.core.game3.party")

return function(game)
  local fails, checks = 0, 0
  local debug, menu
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

  local function boot()
    assert(untilTrue(function() return game.phase == "boot" and game.boot end), "boot not reached")
    debug = game.mods and game.mods.exports and game.mods.exports.adv_debug
    assert(debug, "adv_debug is not loaded")
    menu = debug.menu
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    assert(untilTrue(function() return Runtime.getSession() and game.phase == "field" end), "field not reached")
    U.wait(120)
    local Message = require("src.ui.game3.message")
    for _ = 1, 120 do
      if Message.isOpen and Message.isOpen() then press("b") else U.wait(1) end
    end
  end

  -- Moves the pad to the row called `label` and presses A.
  local function choose(label)
    local page = menu:top()
    for _ = 1, #page.rows do
      if page.rows[page.index].label == label then break end
      press("down")
    end
    check(page.rows[page.index].label == label, "the pad reaches " .. label)
    press("a")
  end
  local function openFromStart(picture)
    local StartMenu = require("src.ui.game3.start_menu")
    press("start")
    U.wait(30)
    for _ = 1, #StartMenu.ENTRIES do
      if StartMenu.cursor == #StartMenu.ENTRIES then break end
      press("down")
    end
    if picture then shot(picture) end
    press("a")
    U.wait(20)
    return check(menu:top() ~= nil, "START's last row opens DEBUG")
  end

  local function saveFile()
    local SaveData = require("src.core.SaveData")
    return SaveData.persistenceFs(), SaveData.saveFilename(Runtime.getSession().version)
  end
  local function heal()
    local session = Runtime.getSession()
    Party.giveMon(session, LEAD, 20)
    local mon = session.party[1]
    mon.hp = 1
    local fs, path = saveFile()
    fs.remove(path .. ".pre-debug")
    fs.write(path, "return {}")
    if not openFromStart("start") then return end
    shot("menu")
    choose("Heal party")
    check(session.party[1].hp > 1, "the party is healed")
    check(fs.read(path .. ".pre-debug") == "return {}", "the first change copies the save")
    shot("heal")
  end

  local function arrived(id, x, y)
    return untilTrue(function()
      return Map.current == id and Player.cellX == x and Player.cellY == y
        and not require("src.core.game3.warp").isBusy()
    end, 900)
  end
  local function warpWithPad()
    choose("Warp to map")
    shot("towns")
    press("select")
    shot("routes")
    for _ = 2, #menu:top().tabs do press("select") end
    press("down")
    press("down")
    press("a")
    shot("town")
    local id = menu:top().title
    press("a")
    check(menu:top() == nil, "the warp leaves the menus")
    untilTrue(function() return debug.world.here():lower() == id:lower() end, 900)
    U.wait(90)
    check(debug.world.here():lower() == id:lower(), "warped to " .. id)
    shot("warped")
  end

  local function switches()
    if not openFromStart() then return end
    choose("Switches")
    for _ = 1, 3 do press("a") press("down") end
    shot("switches")
    press("b")
    shot("menu-on")
    local on = debug.switches
    check(on.noWild and on.walls and on.blind, "the three switches are on")
    press("b")
    press("b")
  end
  -- A free cell of this map with a wall above it.
  local function underWall()
    local Tiles = require("src.core.CollPermissions")
    local def = Map.currentDef()
    local ground = debug.world.ground(Map.current)
    local layout = Map.ensureMidLayout(game, Map.current, def)
    for y = 2, def.height - 1 do
      for x = 1, def.width - 2 do
        if ground.land(x, y) and not ground.taken(x, y) and Tiles.isWall(layout:collAt(x, y - 1)) then return x, y end
      end
    end
  end
  local function walkUp()
    U.hold(game, "up", 24)
    U.wait(30)
    return Player.cellY
  end
  local function walls()
    local x, y = underWall()
    debug.world.warp(Map.current, x, y)
    U.wait(5)
    check(arrived(Map.current, x, y), "stands under a wall")
    debug.switches.walls = false
    check(walkUp() == y, "the wall stops the player")
    debug.switches.walls = true
    check(walkUp() < y, "and not with the switch on")
    shot("wall")
  end

  -- Every map the menu lists.
  local function listed()
    local Places = require("mods.adv_debug.src.Places")
    local world, ids = debug.world, {}
    for _, tab in pairs(Places.group(world.maps(), world.family(), world.nameOf)) do
      for _, place in ipairs(tab) do
        for _, map in ipairs(place.maps) do ids[#ids + 1] = map.id end
      end
    end
    table.sort(ids)
    return ids
  end
  local function landings(ids)
    local Landing = require("mods.adv_debug.src.Landing")
    local spots, none = {}, {}
    for _, id in ipairs(ids) do
      local ground, fly, doors = debug.world.ground(id)
      local x, y
      if ground then x, y = Landing.find(ground, fly, doors) end
      if x then spots[id] = { x, y } else none[#none + 1] = id end
    end
    print(("NOTE %s: %d maps, %d with nowhere to land: %s"):format(VERSION, #ids, #none, table.concat(none, " ")))
    check(#none <= #ids / 50, "nearly every map has a landing")
    return spots
  end
  -- Warps, and waits for the room's own script to stop walking the player.
  -- Answers what went wrong, or nil.
  local function tryWarp(id, x, y)
    local ok, err = pcall(debug.world.warp, id, x, y)
    if not ok then return tostring(err) end
    if not untilTrue(function() return Map.current == id end, 900) then return "never arrived" end
    local landed = Player.cellX == x and Player.cellY == y
    local still, last = 0, nil
    for _ = 1, 400 do
      local cell = Player.cellX .. "," .. Player.cellY
      still = cell == last and still + 1 or 0
      last = cell
      if still > 30 then break end
      U.wait(1)
    end
    local def = Map.currentDef()
    if Player.cellX < 0 or Player.cellY < 0 or Player.cellX >= def.width or Player.cellY >= def.height then
      return "ends out of the map at " .. last
    end
    if not landed and not DRAWN[id] then return "landed elsewhere, " .. last end
  end
  local function sample(ids, spots)
    local bad, tried = {}, 0
    for i = 1, #ids, EVERY do
      local id, spot = ids[i], spots[ids[i]]
      if spot then
        tried = tried + 1
        local wrong = tryWarp(id, spot[1], spot[2])
        if wrong then bad[#bad + 1] = id .. " (" .. wrong .. ")" end
      end
    end
    check(#bad == 0, ("%d warps land where they said %s"):format(tried, table.concat(bad, " ")))
  end

  local ok, err = xpcall(function()
    boot()
    heal()
    warpWithPad()
    switches()
    walls()
    local ids = listed()
    sample(ids, landings(ids))
  end, function(e) return _G.debug.traceback(tostring(e), 2) end)
  if not ok then check(false, tostring(err)) end
  print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
