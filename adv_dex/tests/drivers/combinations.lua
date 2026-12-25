-- Driver: any set of the pack's mods in the real game (tools/driver.sh); each
-- one does its part, and what asks for one that is missing gets the game's
-- own answer (docs/dev/split-plan.md, "Each one alone").
--
--   DRIVER_MODS="adv_wild adv_dexnav" VERSION=emerald \
--     tools/driver.sh adv_dex/tests/drivers/combinations.lua
--
-- tools/combinations.sh runs the plan's eleven sets.  It opens the options
-- page, a wild battle, the DexNav and the Pokedex.  Prints PASS/FAIL lines
-- and quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
local PREFIX = KANTO and "FR_" or ({ emerald = "EM_", ruby = "RU_", sapphire = "SA_" })[VERSION]
local MAP = PREFIX .. (KANTO and "ROUTE_5" or "ROUTE114")
-- The twelve grass slots, out of 100.
local ODDS = { 20, 20, 10, 10, 10, 10, 5, 5, 4, 4, 1, 1 }
-- The page's rows, in its order, by the mod that brings them.
local ROWS = {
  { "adv_wild", "WILD" }, { "adv_wild", "TIME OF DAY" }, { "adv_evos", "TRADE EVOS" }, { "adv_shiny", "SHINY ODDS" },
  { "adv_dexnav", "DEXNAV" }, { "adv_dexnav", "DEXNAV CALL" }, { "adv_dexnav", "DEXNAV CHAIN" },
  { "adv_pokedex", "DEX STYLE" },
}
local MEMBERS = { "adv_wild", "adv_dexnav", "adv_pokedex", "adv_shiny", "adv_evos" }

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
  local Battle = require("src.core.game3.battle")
  local Bridge = require("src.core.game3.battle_bridge")
  local Encounters = require("src.core.game3.encounters")
  local Evolution = require("src.core.game3.evolution")
  local Flags = require("src.core.game3.scripting.flags")
  local Map = require("src.core.game3.map")
  local Party = require("src.core.game3.party")
  local Pokemon = require("src.core.game3.pokemon")
  local Runtime = require("src.core.game3.runtime")
  local Screens = require("src.ui.game3.screens")
  local Space = require("src.core.game3.scripting.space")
  local Stack = require("src.ui.game3.stack")
  local StartMenu = require("src.ui.game3.start_menu")
  local Warp = require("src.core.game3.warp")
  local session
  local have = {}

  local function press(key) U.tap(game, key); U.wait(4) end

  -- Those asked for, and no other.
  local function loaded()
    local asked, names = os.getenv("DRIVER_MODS"), {}
    for _, id in ipairs(MEMBERS) do
      have[id] = game.mods.exports[id]
      if have[id] then names[#names + 1] = id end
      if asked and asked ~= "none" then
        check((have[id] ~= nil) == ((" " .. asked .. " "):find(" " .. id .. " ", 1, true) ~= nil),
          id .. (have[id] and " is in" or " is not"))
      end
    end
    check(#names > 0, "with " .. table.concat(names, ", "))
  end

  local function optionPages()
    local rse, rs = package.loaded["src.ui.game3.rse.option_menu"], package.loaded["src.ui.game3.rs.option_menu"]
    if rse and rse._st and rse._st.pages then return rse._st.pages end
    if rs then return rs._pages end
    local frlg = package.loaded["src.ui.game3.option_menu"]
    return frlg and frlg._pages
  end
  local function options()
    Screens.get("option", session).show({ session = session, game = game })
    U.wait(60)
    local pages, at = optionPages(), 0
    local top = pages and pages[#pages]
    if not check(top, "OPTIONS open") then return end
    for i, row in ipairs(top.rows) do if row.id == "group.adv_dex" then at = i end end
    for _ = 1, 40 do if top.index ~= at then press(top.index < at and "down" or "up") end end
    press("a")
    U.wait(6)
    pages = optionPages()
    local shown, due = {}, {}
    for _, row in ipairs(pages[#pages].rows) do shown[#shown + 1] = row.label end
    for _, row in ipairs(ROWS) do if have[row[1]] then due[#due + 1] = row[2] end end
    check(table.concat(shown, ", ") == table.concat(due, ", "), "one page: " .. table.concat(shown, ", "))
    press("b")
    press("b")
    U.wait(60)
  end

  -- What `n` wild battles would start with; how many are shiny.
  local function countShinies(species, n)
    local start, shiny = Bridge.start, 0
    Bridge.start = function(_, _, encounter)
      if Pokemon.isShiny({ personality = encounter.personality or 1, otId = session.trainerId,
        otSecretId = Pokemon.playerSecretId(session) }) then shiny = shiny + 1 end
      return true
    end
    for _ = 1, n do Bridge.startWild(Runtime._mod, game, { species = species, level = 5 }, {}) end
    Bridge.start = start
    return shiny
  end

  -- The share of the grass' encounters that are of species the map lacks: a
  -- quarter, but for the guests of its own species.
  local function dueShare(own)
    if not have.adv_wild then return 0 end
    have.adv_wild.setOption("timeOfDay", "off")
    local header, share = Encounters.tableFor(MAP), 0
    for i, slot in ipairs(have.adv_wild.guests()[header.mapGroup .. ":" .. header.mapNum].land) do
      if not own[slot.species] then share = share + ODDS[i] / 100 / have.adv_wild.guestOdds end
    end
    return share
  end

  local function wild()
    local own, guests = {}, 0
    for _, slot in ipairs(Encounters.tableFor(MAP).land.slots) do own[slot.species] = true end
    local due = 4000 * dueShare(own)
    for _ = 1, 4000 do
      if not own[Encounters.rollSweetScent(MAP, "land").species] then guests = guests + 1 end
    end
    check(math.abs(guests - due) <= 0.2 * due, ("%d guests of 4000 (%d expected)"):format(guests, due))
    local ratty = Pokemon.speciesFromName("RATTATA")
    if have.adv_shiny then have.adv_shiny.setOption("shinyOdds", "1") end
    local shiny = countShinies(ratty, 200)
    check(have.adv_shiny and shiny == 200 or not have.adv_shiny and shiny <= 2, shiny .. " shinies of 200")
    if have.adv_shiny then have.adv_shiny.setOption("shinyOdds", "game") end
    Bridge.startWild(Runtime._mod, game, { species = ratty, level = 5 }, {})
    check(untilTrue(Battle.isActive, 600), "a wild battle")
    U.wait(200)
    Bridge.finishPending("win")
    check(untilTrue(function() return not Battle.isActive() end), "and it ends")
    U.wait(80)
  end

  local function evolutions()
    Party.giveMon(session, Pokemon.speciesFromName("KADABRA"), 40)
    local target = tonumber((Evolution.levelTarget(session.party[#session.party], session))) or 0
    local due = have.adv_evos and Pokemon.speciesFromName("ALAKAZAM") or 0
    check(target == due, "KADABRA at level 40: " .. (target > 0 and "evolves" or "waits for a trade"))
  end

  local function openNav()
    press("start")
    if not check(untilTrue(function() return Stack.has("start") end, 300), "the START menu") then return nil end
    local row
    for i, entry in ipairs(StartMenu.ENTRIES) do if entry.id == "dexnav" then row = i end end
    check((row ~= nil) == (have.adv_dexnav ~= nil), row and "DEXNAV on it" or "no DEXNAV on it")
    if not row then return nil end
    StartMenu.cursor = row
    press("a")
    return check(Stack.top() and Stack.top().id == "adv_dexnav", "the DexNav opens") and Stack.top().mod
  end
  local function dexNav()
    local screen, guests = openNav(), 0
    if screen then
      for _, line in ipairs(screen.view.cursor.lines) do
        for _, row in ipairs(line.cells) do if row.guest then guests = guests + 1 end end
      end
      check((guests > 0) == (have.adv_wild ~= nil), "with " .. guests .. " guests")
    end
    for _ = 1, 4 do if Stack.top() then press("b") end end
    if not screen then return end
    -- Seven more rolls: at 1/2 almost always, at the game's 1/8192 about 34.
    local species = Pokemon.speciesFromName("RATTATA")
    game.mods.modSave.adv_dexnav.chain = { species = species, count = 500, map = Map.current }
    if have.adv_shiny then have.adv_shiny.setOption("shinyOdds", "2") end
    local n = have.adv_shiny and 200 or 40000
    local shiny = countShinies(species, n)
    check(have.adv_shiny and shiny > 180 or not have.adv_shiny and shiny >= 12 and shiny <= 62,
      ("a long chain: %d shinies of %d"):format(shiny, n))
  end

  local function whereRows(exports)
    local guests, names = 0, 0
    for species = 1, 411 do
      for _, row in ipairs(exports.where(species)) do
        names = names + 1
        if row.guest then guests = guests + 1 end
      end
    end
    check(names > 300 and (guests > 0) == (have.adv_wild ~= nil),
      ("WHERE: %d rows, %d of WILD's"):format(names, guests))
    local rows = exports.where(Pokemon.speciesFromName("ALAKAZAM"))
    check(rows[#rows].note == (have.adv_evos and "LV 37" or "TRADE"), "ALAKAZAM: " .. rows[#rows].note)
  end
  local function pokedex()
    if have.adv_wild then have.adv_wild.setOption("wild", "national") end
    Screens.get("pokedex", session).show(session.dex, { session = session })
    U.wait(30)
    local top = Stack.top()
    local ours = top ~= nil and top.id == "adv_pokedex"
    check(top ~= nil and ours == (have.adv_pokedex ~= nil), ours and "the new Pokedex" or "the game's Pokedex")
    if ours then
      check(#top.mod.roster.values.dex == (have.adv_wild and 2 or 1), "National only with Advance Wild")
      whereRows(have.adv_pokedex)
    end
    Stack.clear()
  end

  local function run()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boots") then return end
    loaded()
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    untilTrue(function() session = Runtime.getSession(); return session and game.phase == "field" end)
    U.wait(60)
    session = Runtime.getSession()
    Party.giveMon(session, Pokemon.speciesFromName("SQUIRTLE"), 50)
    for _, what in ipairs({ "POKEDEX", "POKEMON" }) do
      Flags.setFlag(Space.getStore(), nil, Flags.active(session).IDS["FLAG_SYS_" .. what .. "_GET"], true)
    end
    options()
    Warp.request(Runtime._mod, game, MAP, 8, 8, "down", {})
    untilTrue(function() return Map.current == MAP and not Warp.isBusy() end)
    U.wait(200)
    wild()
    evolutions()
    dexNav()
    pokedex()
  end
  local ok, err = xpcall(run, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  finish()
end
