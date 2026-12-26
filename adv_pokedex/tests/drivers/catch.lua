-- Driver: the entry of a new catch in the real game (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_pokedex/tests/drivers/catch.lua
--
-- Throws Master Balls at wild Pokemon: with each DEX STYLE the entry that
-- opens, its tabs, how it is left and the question about the nickname after
-- it; no entry for one caught before; and the game's own with GAME.  Beside
-- A Tale Across the Sea (its tools/driver.sh), the same in each region.
-- Prints PASS/FAIL lines, writes screenshots to SHOT_DIR and quits with the
-- count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local MASTER_BALL = 1
local KANTO = VERSION == "firered" or VERSION == "leafgreen"

-- The maps of Across the Sea, the colour and the first number of each book.
local SEA = {
  { map = "FR_VIRIDIAN_CITY", x = 26, y = 27, game = "firered", mon = "CATERPIE", number = 10 },
  { map = "EM_ROUTE101", x = 10, y = 10, game = "emerald", mon = "WURMPLE", number = 14 },
}

return function(game)
  local fails, checks = 0, 0
  local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print((cond and "PASS " or "FAIL ") .. VERSION .. ": " .. msg)
    return cond
  end
  local U = require("tests.drivers.util")
  local function untilTrue(fn, limit)
    for _ = 1, limit or 1500 do
      if fn() then return true end
      U.wait(1)
    end
    return false
  end
  local Bag = require("src.core.game3.bag")
  local Battle = require("src.core.game3.battle")
  local Bridge = require("src.core.game3.battle_bridge")
  local Choice = require("src.ui.game3.choice")
  local Dex = require("src.core.game3.dex")
  local Map = require("src.core.game3.map")
  local Party = require("src.core.game3.party")
  local Pokemon = require("src.core.game3.pokemon")
  local Runtime = require("src.core.game3.runtime")
  local Stack = require("src.ui.game3.stack")
  local Ui = require("src.core.game3.battle.ui")
  local Warp = require("src.core.game3.warp")
  local session, exports

  local function shot(name) U.still(game, ("%s/%s-catch-%s.png"):format(SHOTS, VERSION, name)) end
  local function press(key) U.tap(game, key); U.wait(6) end
  local function layer() local top = Stack.top(); return top and top.id end
  local function ours() return layer() == "adv_pokedex" and Stack.top().mod end
  local function reading() return ours() and ours().step == "read" end
  local function theirs() return layer() ~= nil and layer() ~= "adv_pokedex" and Battle._phase == "pokedex_reg" end
  local function asking() return Battle._phase == "catch_nickname_prompt" end
  local function view() return ours().entry.view end

  -- Meets it and throws the ball; ends in its entry or in the question.
  local function catch(name)
    local species = Pokemon.speciesFromName(name)
    while #session.party > 1 do table.remove(session.party) end
    Bag.add(session.bag, MASTER_BALL, 1)
    Bridge.startWild(Runtime._mod, game, { species = species, level = 5 }, {})
    local met = untilTrue(function()
      if Battle._phase == "command" then return true end
      U.tap(game, "a")
    end, 3000)
    if not check(met, name .. " appears") then return end
    U.wait(30)
    Ui._mode = "none"
    Ui._pendingCommand = { kind = "bag", itemId = MASTER_BALL, user = "player" }
    local there = untilTrue(function()
      if reading() or theirs() or asking() then return true end
      U.tap(game, "a")
    end, 3000)
    return check(there and Dex.isCaught(session.dex, species), name .. " is caught") and species
  end

  -- Says no to the nickname, or yes and leaves the keyboard.
  local function nickname(name, yes)
    if not check(untilTrue(asking, 600), name .. ": the nickname is asked") then return end
    untilTrue(function() return Choice.active end, 600)
    U.wait(5)
    shot(name:lower() .. "-nickname")
    if yes then
      press("a")
      check(untilTrue(function() return layer() == "naming" end, 300), "YES: the keyboard")
      U.wait(30)
      shot(name:lower() .. "-naming")
      press("start")
      untilTrue(function()
        if layer() ~= "naming" then return true end
        press("a")
      end, 60)
    else
      press("b")
    end
    check(untilTrue(function()
      if not Battle.isActive() then return true end
      U.tap(game, "b")
    end, 3000), "the battle ends")
    check(session.party[2] and Pokemon.speciesOf(session.party[2]) == Pokemon.speciesFromName(name),
      name .. " is in the party")
    U.wait(60)
  end

  local function leave(key)
    press(key)
    check(untilTrue(function() return not ours() end, 200), key:upper() .. " leaves the entry")
  end

  -- With DEVICE: its tabs, SELECT and A.
  local function device(name)
    local species = catch(name)
    if not (species and check(reading(), name .. ": the new Pokedex's entry opens")) then return end
    check(view().species == species and view().caught and view().fresh, "it is its own, caught")
    shot("device")
    press("select")
    press("down")
    check(reading() and view().species == species, "SELECT and DOWN stay")
    for _, tab in ipairs({ "WHERE", "STATS", "EVO", "MOVES" }) do
      press("right")
      check(view().tab == tab, "RIGHT: " .. tab)
      shot("device-" .. tab:lower())
    end
    press("right")
    leave("a")
    nickname(name)
    catch(name)
    check(asking(), "caught before: no entry")
    nickname(name, true)
  end

  -- With the other two, B from INFO and A from a page without its picture.
  local function style(value, name, other)
    exports.setOption("dexStyle", value)
    if catch(name) and check(reading(), value .. ": its entry opens") then
      shot(value)
      leave("b")
      nickname(name)
    end
    if catch(other) and check(reading(), value .. ": and the next one's") then
      if value == "dark" then
        press("a")
        check(reading() and view().reading, "A: the game's text")
        shot("dark-text")
      else
        for _ = 1, 3 do press("right") end
        shot(value .. "-evo")
      end
      leave("a")
      nickname(other)
    end
    exports.setOption("dexStyle", "device")
  end

  local function original(name)
    exports.setOption("dexStyle", "game")
    if catch(name) then
      check(theirs(), "GAME: the game's own entry")
      U.wait(60)
      shot("game")
      untilTrue(function()
        if asking() then return true end
        press("a")
      end, 300)
      nickname(name)
    end
    exports.setOption("dexStyle", "device")
  end

  -- With Advance Wild on NATIONAL, one past Kanto's 151.
  local function national(wild)
    wild.setOption("wild", "national")
    if catch("ZIGZAGOON") and check(reading(), "NATIONAL: one from another region has its entry") then
      check(view().number == Pokemon.national(view().species) or not KANTO, "with its National number")
      shot("national")
      leave("b")
      nickname("ZIGZAGOON")
    end
    wild.setOption("wild", "region")
  end

  local function region(row)
    Warp.request(Runtime._mod, game, row.map, row.x, row.y, "down", {})
    check(untilTrue(function() return Map.current == row.map and not Warp.isBusy() end), "goes to " .. row.map)
    U.wait(60)
    if catch(row.mon) and check(reading(), row.map .. ": the new Pokedex's entry opens") then
      check(view().number == row.number, "with its number there: " .. tostring(view().number))
      shot("sea-" .. row.game)
      leave("b")
      nickname(row.mon)
    end
  end

  untilTrue(function() return game.phase == "boot" and game.boot end)
  game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
  untilTrue(function() return Runtime.getSession() and game.phase == "field" end, 2500)
  U.wait(60)
  session, exports = Runtime.getSession(), game.mods.exports.adv_pokedex
  Party.giveMon(session, Pokemon.speciesFromName("BLAZIKEN"), 60)
  if game.mods.exports.adv_across_the_sea then
    for _, row in ipairs(SEA) do region(row) end
  else
    -- Kanto's games write down only their own until the National Pokedex.
    device(KANTO and "CATERPIE" or "ZIGZAGOON")
    style("notebook", "PIDGEY", "EEVEE")
    style("dark", "ZUBAT", "ONIX")
    original("RATTATA")
    if KANTO and game.mods.exports.adv_wild then national(game.mods.exports.adv_wild) end
  end
  print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
