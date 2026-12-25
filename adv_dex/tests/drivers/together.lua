-- Driver: the Advance Dex pack beside Advance Challenge's and Advance Moves' in
-- the real game (tools/driver.sh, with their mods' folders from their own
-- repositories):
--
--   VERSION=emerald tools/driver.sh adv_dex/tests/drivers/together.lua <each folder>...
--
-- Advance Scaling's WILD SCALING on WILD's guests and on the DexNav's chain,
-- Advance Moves' learnsets and types in the Pokedex, WILD on NATIONAL.  Prints
-- PASS/FAIL lines, writes a screenshot to SHOT_DIR and quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
local PREFIX = KANTO and "FR_" or ({ emerald = "EM_", ruby = "RU_", sapphire = "SA_" })[VERSION]
local GUEST_MAP = KANTO and "ROUTE_5" or "ROUTE114"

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
  local Bridge = require("src.core.game3.battle_bridge")
  local Dex = require("src.core.game3.dex")
  local Encounters = require("src.core.game3.encounters")
  local Map = require("src.core.game3.map")
  local Party = require("src.core.game3.party")
  local Pokemon = require("src.core.game3.pokemon")
  local Runtime = require("src.core.game3.runtime")
  local Screens = require("src.ui.game3.screens")
  local Stack = require("src.ui.game3.stack")
  local Warp = require("src.core.game3.warp")
  local session, dex, challenge

  local function press(key) U.tap(game, key); U.wait(4) end
  local function shot(name) U.still(game, ("%s/%s-together-%s.png"):format(SHOTS, VERSION, name)) end

  -- What a wild battle would start with.
  local function fight(species, level)
    local start, got = Bridge.start, nil
    Bridge.start = function(_, _, encounter) got = encounter; return true end
    Bridge.startWild(Runtime._mod, game, { species = species, level = level }, {})
    Bridge.start = start
    return got
  end

  local function scaling()
    local name = PREFIX .. GUEST_MAP
    Warp.request(Runtime._mod, game, name, 8, 8, "down", {})
    if not check(untilTrue(function() return Map.current == name and not Warp.isBusy() end), "goes to " .. name) then
      return
    end
    local header = Encounters.tableFor(name)
    local guests, native = game.mods.exports.adv_wild.guests()[header.mapGroup .. ":" .. header.mapNum].land,
      header.land.slots
    local own = native[1]
    local guest
    for i = 1, 12 do if guests[i].species ~= native[i].species then guest = guest or guests[i] end end
    local top, table = 0, header.land.slots
    for _, slot in ipairs(native) do top = math.max(top, slot.maxLevel) end
    for _, level in ipairs({ guest.minLevel, guest.maxLevel }) do
      local raised = fight(guest.species, level)
      check(raised.level > level and raised.level <= 50, ("the guest %s goes from %d to %d"):format(
        Pokemon.name(guest.species), level, raised.level))
    end
    local raised = fight(own.species, own.minLevel).level
    check(raised > own.minLevel, "and the map's own " .. Pokemon.name(own.species) .. " too, to " .. raised)
    check(header.land.slots == table, "the game's table is the game's")
    challenge.setOption("wildScaling", "off")
    check(fight(guest.species, guest.minLevel).level == guest.minLevel, "WILD SCALING off: as rolled")
    challenge.setOption("wildScaling", "on")
  end

  local function pokedex()
    for nat = 1, 386 do
      local species = Pokemon.speciesFromNational(nat)
      Dex.setSeen(session.dex, species)
      Dex.setCaught(session.dex, species)
    end
    game.mods.exports.adv_wild.setOption("wild", "national")
    Screens.get("pokedex", session).show(session.dex, { session = session })
    U.wait(5)
    local top = Stack.top()
    if not check(top.id == "adv_pokedex", "the new Pokedex opens") then return end
    local screen, types = top.mod, top.mod.roster.values.type
    check(types[#types] == "FAIRY", "FAIRY is one of the filter's types: " .. types[#types])
    screen.roster:find(Pokemon.speciesFromName(KANTO and "CLEFAIRY" or "RALTS"))
    press("a")
    check(untilTrue(function() return screen.entry and not screen.swipe end, 200), "A: the entry")
    press("left")
    shot("moves")
    check(screen.entry.view.tab == "MOVES" and #screen.entry.view.page() > 0, "with Advance Moves' moves")
    local bad = 0
    for nat = 1, 386 do
      screen.entry.view.show(Pokemon.speciesFromNational(nat))
      for _, tab in ipairs({ "INFO", "WHERE", "STATS", "EVO", "MOVES" }) do
        screen.entry.view.tab = tab
        if not pcall(screen.entry.view.page) then bad = bad + 1 end
      end
    end
    check(bad == 0, "every page of the 386 can be read")
    Stack.clear()
  end

  local function run()
    untilTrue(function() return game.phase == "boot" and game.boot end)
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end), "a new game") then
      return
    end
    U.wait(60)
    session, dex, challenge = Runtime.getSession(), game.mods.exports.adv_pokedex, game.mods.exports.adv_scaling
    local moves = game.mods.exports.adv_movesets or game.mods.exports.adv_moves
    if not check(dex and challenge and moves, "the Pokedex, the scaling and the moves are in") then return end
    session.party = {}
    for _ = 1, 3 do Party.giveMon(session, Pokemon.speciesFromName("RATTATA"), 60) end
    challenge.setOption("wildScaling", "on")
    scaling()
    pokedex()
  end
  local ok, err = xpcall(run, debug.traceback)
  if not ok then check(false, tostring(err)) end
  finish()
end
