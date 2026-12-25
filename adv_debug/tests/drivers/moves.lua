-- Driver: the debug menu's Advance Moves page in the real game
-- (tools/driver.sh), with that pack's mods beside it.
--
--   VERSION=... tools/driver.sh adv_debug/tests/drivers/moves.lua <each mod's folder>
--
-- With the pad: an option now and one for the next start, a new move taught
-- over another, the TMs and items, every tutor gone to and spoken to,
-- Mr. EV's family met, two
-- animations seen, and the three foes hit from both sides of their stats.
-- ADV_SHOW=1 also sees every new move's animation in a row.
-- Screenshots go to SHOT_DIR.
local lib = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_debug/tests/drivers/lib.lua")
local U = require("tests.drivers.util")
local Anim = require("src.core.game3.battle.anim")
local Bag = require("src.core.game3.bag")
local Battle = require("src.core.game3.battle")
local Choice = require("src.ui.game3.choice")
local Field = require("src.core.game3.field")
local Flags = require("src.core.game3.scripting.flags")
local Map = require("src.core.game3.map")
local Message = require("src.ui.game3.message")
local Party = require("src.core.game3.party")
local Rules = require("src.core.game3.battle.rules")
local Space = require("src.core.game3.scripting.space")
local Warp = require("src.core.game3.warp")

local SNORLAX, GROWLITHE = 143, 58
local TACKLE, WATER_GUN = 33, 55

return function(game)
  local D = lib(game)
  local moves, fight, sawDouble

  local function openTests()
    D.openMenu()
    D.choose("Advance Moves")
    if D.menu:top().tab == 1 then D.press("select") end
  end

  local function options()
    D.openMenu()
    D.choose("Advance Moves")
    D.shot("moves-options")
    D.equal(D.value("SPLIT"), "ON", "SPLIT is read")
    D.choose("SPLIT")
    D.check(moves.enabled() == false, "SPLIT off counts at once")
    D.check(D.menu:top().note == nil, "with nothing to wait for")
    D.press("a")
    D.check(moves.enabled() == true, "and on again")
    D.choose("MOVE DATA")
    D.equal(D.value("MOVE DATA"), "ORIGINAL", "MOVE DATA changes")
    D.check(D.menu:top().note ~= nil, "and says it waits for the next start")
    D.shot("moves-note")
    D.press("a")
    D.equal(D.value("MOVE DATA"), "MODERN", "and goes back")
    D.press("b", 3)
  end

  local function teach()
    openTests()
    D.shot("moves-tests")
    D.choose("Teach a new move")
    D.shot("moves-teach")
    local id = moves.NewMoves.records.PLAY_ROUGH.number
    D.choose("Play Rough")
    D.shot("moves-pupils")
    D.press("a")
    D.shot("moves-forget")
    D.press("a")
    D.equal(D.session().party[1].moves[1], id, "taught in the place of the first move")
    D.press("b", 2)
  end

  local function bag()
    for _, label in ipairs({ "Every new TM", "Every new item" }) do D.choose(label) end
    local missing = 0
    for id in pairs(moves.machines) do if not Bag.has(D.session().bag, id) then missing = missing + 1 end end
    for id in pairs(moves.Items.BY_NUMBER) do if not Bag.has(D.session().bag, id) then missing = missing + 1 end end
    D.equal(missing, 0, "every TM and item is in the bag")
    D.shot("moves-given")
    D.press("b", 3)
  end

  local function speak()
    for _ = 1, 12 do
      if Choice.active then return #Choice.options end
      U.tap(game, "a")
      U.wait(30)
    end
    return 0
  end
  local function tutors()
    for i = 1, 5 do
      openTests()
      D.choose("Go to a tutor")
      if i == 1 then D.shot("moves-tutors") end
      D.check(#D.menu:top().rows == 5, "five tutors")
      D.press("down", i - 1)
      D.press("a")
      U.wait(60)
      D.untilTrue(function() return not Warp.isBusy() and not Field.isLocked() end, 600)
      U.wait(40)
      D.check(Flags.countBadges(Space.getStore()) >= moves.Tutors.ROWS[i].badges, "with the badges it asks for")
      D.equal(speak(), #moves.Tutors.ROWS[i].moves + 1, Map.current .. ": the tutor answers")
      if i == 5 then D.shot("moves-tutor") end
      for _ = 1, 30 do
        if not (Choice.active or Message.open or Field.isLocked()) then break end
        U.tap(game, "b")
        U.wait(15)
      end
    end
  end

  -- Until a show ends by itself; answers how many animations it played.
  local function goToFamily(picture)
    openTests()
    D.choose("Meet Mr. EV's family")
    if picture then D.shot(picture) end
    D.press("a")
  end
  local function family()
    goToFamily("moves-family-list")
    D.untilTrue(function() return not Warp.isBusy() and Message.open end, 900)
    local there = moves.training.Family.wallAt(Map.current)
    D.check(Message.open and there, Map.current .. ": the family comes to meet you")
    U.wait(60)
    D.shot("moves-family")
    D.untilTrue(function()
      U.tap(game, "a")
      U.wait(8)
      return not (Message.open or Field.isLocked() or Space.getVm():isRunning())
    end, 300)
    goToFamily()
    D.check(D.menu:top() and D.menu:top().note ~= nil, "already there, it says to come in again")
    D.press("b", 4)
  end

  local function watch(picture, limit)
    local launch, count = Anim.launchMove, 0
    Anim.launchMove = function(...)
      count = count + 1
      return launch(...)
    end
    D.check(D.untilTrue(Battle.isActive, 900), "the battle starts")
    if picture then
      D.untilTrue(function() return count == 1 end, 3000)
      U.wait(30)
      D.shot(picture)
    end
    local over = D.untilTrue(function() return not Battle.isActive() and not Field.isLocked() end, limit or 6000)
    Anim.launchMove = launch
    D.check(over and game.phase == "field", "and ends by itself")
    U.wait(40)
    return count
  end
  local function animations()
    local before = #D.session().party[1].moves
    openTests()
    D.choose("See animations")
    D.shot("moves-animations")
    D.choose("Play Rough")
    D.equal(watch("moves-show"), 2, "Play Rough from both sides")
    openTests()
    D.choose("See animations")
    D.press("select")
    D.choose("Surf")
    D.equal(watch(), 2, "one of the game's own")
    openTests()
    D.choose("See animations")
    D.press("a")
    if os.getenv("ADV_SHOW") then
      D.check(watch(nil, 90000) >= 2 * moves.NewMoves.numbers.TRICK_ROOM - 2 * 355, "every new move in a row")
    else
      D.untilTrue(function() return Battle._phase == "adv_debug_show" end, 3000)
      U.wait(60)
      U.hold(game, "b", 5)
      D.check(D.untilTrue(function() return not Battle.isActive() end, 900), "B ends the row of them")
      U.wait(60)
    end
    D.equal(#D.session().party[1].moves, before, "the party as it was")
  end

  -- The damage of the lead's first move to the first foe.  A critical hit
  -- would double one side: dummies() leaves them out.
  local function hit(label, move, picture)
    local mon = D.session().party[1]
    mon.moves[1], mon.pp[1], mon.maxPp[1] = move, 35, 35
    openTests()
    D.choose(label)
    D.check(D.untilTrue(Battle.isActive, 900), label .. " starts")
    local function mash(until_)
      return D.untilTrue(function()
        if until_() then return true end
        U.tap(game, "a")
        return false
      end, 1500)
    end
    mash(function() return Battle._phase == "command" end)
    if picture then D.shot(picture) end
    sawDouble = Battle.getState().double
    local foe = Battle.getState().enemy
    local full = foe.mon.hp
    if not sawDouble then mash(function() return foe.hp and foe.hp < full or foe.mon.hp < full end) end
    local damage = full - (foe.hp or foe.mon.hp)
    Battle.abort("run")
    U.wait(90)
    return damage
  end
  local function dummies()
    local def, spd = "Foe of high Defense", "Foe of high Sp. Def"
    local roll = Rules.crit.roll
    Rules.crit.roll = function() return false end
    for _, row in ipairs({ { "Tackle", TACKLE, def, spd }, { "Water Gun", WATER_GUN, spd, def } }) do
      local hard, soft = hit(row[3], row[2], "moves-dummy"), hit(row[4], row[2])
      D.check(hard > 0 and soft > 4 * hard, ("%s: %d on the hard side, %d on the soft one"):format(row[1], hard, soft))
    end
    Rules.crit.roll = roll
    hit("Double battle", TACKLE, "moves-double")
    D.check(sawDouble, "it was a double battle")
    D.equal(fight.last, "run", "back from the double battle")
  end

  D.run(function()
    fight = D.boot().fight
    moves = require("mods.adv_debug.src.MovesMods").exports(function(id)
      return game.mods.exports[id] and { exports = game.mods.exports[id] }
    end)
    assert(moves and moves.NewMoves and moves.Items and moves.enabled, "a mod of the Advance Moves pack is missing")
    Party.giveMon(D.session(), SNORLAX, 50)
    Party.giveMon(D.session(), GROWLITHE, 30)
    options()
    teach()
    bag()
    tutors()
    family()
    animations()
    dummies()
  end)
end
