-- Driver: the debug menu's Advance Challenge page in the real game
-- (tools/driver.sh), with that mod, or the ones it is split into, beside it.
--
--   VERSION=... tools/driver.sh adv_debug/tests/drivers/challenge.lua <adv_challenge folder>
--
-- With the pad: an option of the mod; the first leader's team on ULTRA with
-- eight badges, the fight with them, what the AI thought, the same boss
-- again, and the options and badges as before; then the level cap and the
-- party raised to it.  Screenshots go to SHOT_DIR.
local lib = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_debug/tests/drivers/lib.lua")
local U = require("tests.drivers.util")
local Battle = require("src.core.game3.battle")
local Choice = require("src.ui.game3.choice")
local Field = require("src.core.game3.field")
local Party = require("src.core.game3.party")

local KANTO = { firered = true, leafgreen = true }
local MEWTWO, MAGIKARP, SURF, SPLASH = 150, 129, 57, 150

return function(game)
  local D = lib(game)
  local boss = KANTO[os.getenv("ADV_DRIVER_VERSION")] and "Brock" or "Roxanne"
  local challenge, fight, story

  local function openTests()
    D.openMenu()
    D.choose("Advance Challenge")
    if D.menu:top().tab == 1 then D.press("select") end
  end
  local function party(...)
    local session = D.session()
    for i = #session.party, 1, -1 do session.party[i] = nil end
    for i, row in ipairs({ ... }) do
      Party.giveMon(session, row[1], row[2])
      session.party[i].moves[1] = row[3]
    end
  end
  local function playOut()
    fight.last = nil
    D.press("a")
    if not D.check(D.untilTrue(Battle.isActive, 900), "the battle starts") then return end
    local during = { difficulty = challenge.option("difficulty"), badges = story.marks:badgeCount(),
      trainer = Battle.getState().trainerId, count = #Battle.getState().foeParty }
    D.untilTrue(function()
      if fight.last then return true end
      -- No to changing Pokemon before the next one.
      U.tap(game, Choice.active and "b" or "a")
      return false
    end, 6000)
    D.untilTrue(function() return not Field.isLocked() end, 300)
    U.wait(60)
    return fight.last, during
  end

  local function option()
    D.openMenu()
    D.choose("Advance Challenge")
    D.shot("challenge-options")
    D.choose("LEVEL CAP")
    D.equal(challenge.option("levelCap"), "on", "an option changes in place")
    D.press("b", 3)
  end

  local function choose()
    openTests()
    D.shot("challenge-tests")
    D.choose("Fight a boss")
    D.press("a", 2)
    D.equal(D.value("DIFFICULTY"), "ULTRA", "ULTRA is chosen")
    D.choose("TRAINER DEX")
    D.choose("Badges")
    D.press("right", 1)
    D.press("a")
    D.shot("challenge-bosses")
    D.equal(challenge.option("difficulty"), "normal", "and the save's own is not touched")
    D.choose(boss, true)
    if not D.menu:top().rows[D.menu:top().index].battle then D.press("a") end
  end

  local function seeTeam()
    D.press("start")
    local plain = D.menu:top()
    D.check(#plain.rows >= 7, #plain.rows - 2 .. " Pokemon on ULTRA")
    D.shot("challenge-team")
    D.equal(challenge.option("difficulty"), "normal", "seeing it leaves the options alone")
    D.press("b")
  end

  local function fightBoss()
    local result, during = playOut()
    D.equal(result, "win", "the boss is beaten")
    D.equal(during.difficulty, "ultra", "fought on ULTRA")
    D.check(during.count >= 5, during.count .. " Pokemon in the battle")
    D.check(during.badges > 0, during.badges .. " badges in the battle")
    D.equal(challenge.option("difficulty"), "normal", "the difficulty is back")
    D.equal(challenge.option("trainerDex"), "regional", "the trainer Pokedex too")
    D.equal(story.marks:badgeCount(), 0, "and the badges")
    return during
  end

  local function thoughts()
    openTests()
    D.choose("What the AI thought")
    D.check(#D.menu:top().rows > 0, #D.menu:top().rows .. " choices kept")
    D.shot("challenge-ai")
    D.press("a")
    D.check(#D.menu:top().rows >= 4, "with a score for each move")
    D.shot("challenge-ai-turn")
    D.press("b", 2)
  end

  local function again(before)
    party({ MAGIKARP, 5, SPLASH })
    D.shot("challenge-again")
    D.choose("The same boss again", true)
    local result, during = playOut()
    D.equal(result, "lose", "lost this time")
    D.equal(during.trainer .. during.difficulty .. during.badges, before.trainer .. "ultra" .. before.badges,
      "the same boss as it was")
    D.equal(challenge.option("difficulty"), "normal", "and put back after a loss")
    openTests()
    D.check(D.value("The same boss again"):find("lost") ~= nil, "it says how it went")
    D.shot("challenge-thought-lost")
    D.choose("What the AI thought")
    D.shot("challenge-ai-lost")
    D.press("a")
    D.shot("challenge-ai-lost-turn")
    D.press("b", 2)
  end

  local function cap()
    party({ MEWTWO, 100, SURF }, { MAGIKARP, 5, SPLASH })
    D.press("b")
    D.choose("Advance Challenge")
    local level = challenge.levelCap()
    D.equal(D.value("Level cap now"), "Lv " .. level, "the cap now")
    D.choose("Raise the party to it")
    D.equal(D.session().party[2].level, level, "who was under it is at it")
    D.equal(D.session().party[1].level, 100, "who was over it stays")
    D.shot("challenge-cap")
  end

  D.run(function()
    local exports = D.boot()
    fight, story = exports.fight, exports.story
    local all = game.mods.exports
    challenge = require("mods.adv_debug.src.ChallengeMods").exports(function(id) return { exports = all[id] } end)
    assert(challenge, "no part of Advance Challenge is loaded")
    party({ MEWTWO, 100, SURF })
    option()
    choose()
    seeTeam()
    local before = fightBoss()
    thoughts()
    again(before)
    cap()
  end)
end
