-- Driver: Battle of the debug menu, in the real game (tools/driver.sh).
--
--   VERSION=... tools/driver.sh adv_debug/tests/drivers/battle.lua [<another mod's folder>...]
--
-- With the pad: sees a boss's team, fights them and wins, fights a strong
-- one and loses, fights a trainer and a shiny wild Pokemon made to measure,
-- and after each checks that the party, bag, money, Pokedex and flags are as
-- before.  Then it reads the team of every trainer listed and copies one.
-- Screenshots go to SHOT_DIR.  With Advance Challenge there, ADV_DIFFICULTY
-- (hard, ultra) sets its difficulty first.
local lib = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_debug/tests/drivers/lib.lua")
local U = require("tests.drivers.util")
local Battle = require("src.core.game3.battle")
local BattleBridge = require("src.core.game3.battle_bridge")
local Field = require("src.core.game3.field")
local Map = require("src.core.game3.map")
local Player = require("src.core.game3.player")
local Party = require("src.core.game3.party")
local Pokemon = require("src.core.game3.pokemon")
local Bag = require("src.core.game3.bag")
local Space = require("src.core.game3.scripting.space")

local KANTO = { firered = true, leafgreen = true }
local MEWTWO, MEW, MAGIKARP = 150, 151, 129
local SURF, SPLASH, POTION = 57, 150, 13

return function(game)
  local D = lib(game)
  local fight

  local function flat(value, path, out)
    if type(value) ~= "table" then out[#out + 1] = path .. "=" .. tostring(value) return out end
    for k, v in pairs(value) do flat(v, path .. "." .. tostring(k), out) end
    return out
  end
  -- Everything a battle must leave alone, as one text.
  local function state()
    local session, store, out = D.session(), Space.getStore(), {}
    for _, key in ipairs({ "party", "bag", "money", "coins", "dex", "gameStats" }) do flat(session[key], key, out) end
    flat(store.flags, "flags", out)
    flat(store.vars, "vars", out)
    flat({ Map.current, Player.cellX, Player.cellY }, "place", out)
    table.sort(out)
    return table.concat(out, "\n")
  end

  -- Each row: species, level and the first move, which mashing A picks.
  local function party(...)
    local session = D.session()
    for i = #session.party, 1, -1 do session.party[i] = nil end
    for i, row in ipairs({ ... }) do
      Party.giveMon(session, row[1], row[2])
      session.party[i].moves[1] = row[3]
    end
  end

  -- From the A that starts it to the field again; answers the result.
  local function playOut(picture)
    fight.last = nil
    D.press("a")
    if not D.check(D.untilTrue(Battle.isActive, 900), "the battle starts") then return end
    D.check(D.menu:top() == nil, "out of the menus")
    if picture then
      D.untilTrue(function() return Battle._phase == "command" end, 3000)
      D.shot(picture)
    end
    local info = Battle.getState()
    local seen = { trainerId = info.trainerId, enemy = info.enemy.mon, double = info.double }
    D.untilTrue(function()
      if fight.last then return true end
      U.tap(game, "a")
      return false
    end, 9000)
    D.untilTrue(function() return not Field.isLocked() end, 300)
    U.wait(60)
    D.check(not Field.isLocked() and game.phase == "field", "back on the map, free to walk")
    return fight.last, seen
  end

  local function expectBack(before, what)
    D.check(state() == before, what .. ": everything as before")
  end

  local function seeTeam()
    D.press("start")
    local page = D.menu:top()
    D.check(page.rows[#page.rows - 1].label == "Fight", "START shows the team")
    D.shot("team")
    D.press("a")
    D.equal(D.menu:top().rows[1].label, "Level", "A opens a Pokemon")
    D.shot("team-mon")
    D.press("b", 2)
  end

  local function winAgainstBoss()
    party({ MEWTWO, 100, SURF }, { MEW, 100, SURF })
    Bag.add(D.session().bag, POTION, 3)
    D.openMenu()
    D.choose("Battle")
    D.shot("bosses")
    D.choose(KANTO[D.version] and "Brock" or "Roxanne", true)
    -- Emerald's leaders have rematches: their battles come first.
    if not D.menu:top().rows[D.menu:top().index].battle then
      D.press("a")
      D.shot("battles")
    end
    seeTeam()
    local wanted = D.menu:top().rows[D.menu:top().index].battle.id
    local before = state()
    local result, seen = playOut("boss-battle")
    D.equal(result, "win", "the boss is beaten")
    D.equal(seen.trainerId, wanted, "the trainer's own battle")
    expectBack(before, "a win")
  end

  local function loseAgainstChampion()
    party({ MAGIKARP, 5, SPLASH })
    D.openMenu()
    D.choose("Battle")
    local page = D.menu:top()
    for i, row in ipairs(page.rows) do if tostring(row.value):find("^Champion") then page:pick(i) break end end
    if not page.rows[page.index].battle then D.press("a") end
    local before = state()
    D.equal((playOut()), "lose", "the champion wins")
    expectBack(before, "a loss, with no black-out")
    D.shot("after-loss")
  end

  local function trainersTab()
    party({ MEWTWO, 100, SURF }, { MEW, 100, SURF })
    D.openMenu()
    D.choose("Battle")
    D.press("select")
    D.shot("trainers")
    D.choose("Twins")
    D.shot("twins")
    local before = state()
    local result, seen = playOut("double")
    D.equal(result, "win", "the twins are beaten")
    D.check(seen and seen.double, "in a double battle")
    expectBack(before, "a double battle")
  end

  local function wildTab()
    D.openMenu()
    D.choose("Battle")
    D.press("select")
    D.choose("Species")
    D.choose("Eevee")
    D.choose("Level")
    D.press("left", 4)
    D.press("a")
    D.choose("Moves")
    D.choose("Move 1")
    D.press("select")
    D.choose("Growl")
    D.shot("wild-moves")
    D.press("b")
    D.choose("Shiny")
    D.shot("wild")
    D.choose("Fight", true)
    local before = state()
    local result, seen = playOut("wild-battle")
    D.equal(result, "win", "the wild one is beaten")
    D.equal(seen.enemy.species .. " " .. seen.enemy.level, "133 10", "it is the one asked for")
    D.equal(Pokemon.moveName(seen.enemy.moves[1]):upper(), "GROWL", "with its move")
    D.check(Pokemon.isShiny(seen.enemy), "and shiny")
    expectBack(before, "a wild battle")
  end

  local function caught()
    local before = #D.session().party
    fight:start({ species = 16, level = 5 }, { wild = true })
    D.untilTrue(Battle.isActive, 900)
    Party.giveMon(D.session(), 16, 5)
    BattleBridge.finishPending("caught")
    U.wait(60)
    D.equal(#D.session().party, before + 1, "a caught Pokemon stays")
  end

  local function everyTeam()
    local Team = require("mods.adv_debug.src.Team")
    local Rosters = require("mods.adv_debug.src.Rosters")
    local Page = require("mods.adv_debug.src.Battle")
    local parts = fight.env.parts
    local bosses, others = Rosters.group(Page.read(parts), { family = D.exports.world.family(), rival = "BLUE" })
    local bad, count, last = {}, 0, nil
    for _, groups in ipairs({ bosses, others }) do
      for _, group in ipairs(groups) do
        for _, battle in ipairs(group.battles) do
          count = count + 1
          local ok, why = pcall(function()
            for _, mon in ipairs(Team.build(parts, battle.id)) do Team.describe(parts, mon) end
          end)
          if not ok then bad[#bad + 1] = battle.id .. ": " .. tostring(why) end
        end
      end
    end
    for _, boss in ipairs(bosses) do if boss.kind == "Champion" then last = boss.battles[1].id end end
    D.check(#bad == 0, ("%d teams read, %d bosses %s"):format(count, #bosses, table.concat(bad, " ")))
    return last
  end

  local function copyTeam(id)
    local TeamPage = require("mods.adv_debug.src.TeamPage")
    D.openMenu()
    TeamPage.open({ menu = D.menu, parts = fight.env.parts, fight = fight }, "Champion", id)
    D.choose("Copy to my party")
    D.shot("copied")
    local foe = fight.env.parts.Trainers.foeFromId(id)
    local mine, same = D.session().party, true
    for i, mon in ipairs(foe.party) do
      local own = mine[i]
      same = same and own and own.species == mon.species and own.level == mon.level and own.hp == own.maxHp
        and (tonumber(own.heldItem) or 0) == (tonumber(mon.heldItem) or 0) and own.ivs.atk == mon.ivs.atk
        and own.otId == D.session().trainerId and (not mon.moves or own.moves[1] == mon.moves[1])
    end
    D.check(same and #mine == #foe.party, "the party is the champion's team, the player's own")
    D.press("b", 3)
  end

  -- What Advance Challenge makes of the first leader shows in the team.
  local function difficulty()
    local level, challenge = os.getenv("ADV_DIFFICULTY"), game.mods.exports.adv_challenge
    if not (level and challenge) then return end
    local Team = require("mods.adv_debug.src.Team")
    local id = KANTO[D.version] and 414 or 265
    local plain = #Team.build(fight.env.parts, id)
    challenge.setOption("difficulty", level)
    local team = Team.build(fight.env.parts, id)
    D.check(#team > plain, ("%s: %d Pokemon, not %d"):format(level, #team, plain))
    D.check(Team.describe(fight.env.parts, team[1]).nature ~= nil, "with their natures")
  end

  D.run(function()
    fight = D.boot().fight
    difficulty()
    winAgainstBoss()
    loseAgainstChampion()
    trainersTab()
    wildTab()
    caught()
    copyTeam(everyTeam())
  end)
end
