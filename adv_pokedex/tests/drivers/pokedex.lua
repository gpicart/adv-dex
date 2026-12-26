-- Driver: the new Pokedex in the real game (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_pokedex/tests/drivers/pokedex.lua
--
-- With the pad: the cover, its filters, the swipe, the entry's tabs, the next
-- Pokemon, SELECT and B; and asks WHERE about every species.  With
-- DRIVER_MODS=adv_pokedex, what it knows without the other mods.  Prints
-- PASS/FAIL lines, writes screenshots to SHOT_DIR and quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"

-- Two caught, one after the other in the region's Pokedex; the third is only
-- seen and the fourth not even that.
local MONS = KANTO and { "CHARIZARD", "SQUIRTLE", "WARTORTLE", "BLASTOISE" }
  or { "BLAZIKEN", "MUDKIP", "MARSHTOMP", "SWAMPERT" }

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
  local Dex = require("src.core.game3.dex")
  local Pokemon = require("src.core.game3.pokemon")
  local Screens = require("src.ui.game3.screens")
  local Stack = require("src.ui.game3.stack")
  local Native = require(KANTO and "src.ui.game3.pokedex" or "src.ui.game3.rse.pokedex")
  local Flags = require("src.core.game3.scripting.flags")
  local Font = require("src.ui.game3.frlg_font")
  local Space = require("src.core.game3.scripting.space")
  local session, exports, wild, closed
  local ids = {}

  local function press(key, times)
    for _ = 1, times or 1 do U.tap(game, key); U.wait(4) end
  end
  local function shot(name) U.still(game, ("%s/%s-dex-%s.png"):format(SHOTS, VERSION, name)) end
  local function layer() local top = Stack.top(); return top and top.id end
  local function screen() return Stack.top().mod end
  local function isOurs() return layer() == "adv_pokedex" end
  local function resting() return isOurs() and not screen().swipe end
  local function onCover() return resting() and not screen().entry end
  local function onEntry() return resting() and screen().entry end
  local function view() return screen().entry.view end
  local function roster() return screen().roster end
  local function nativeList()
    if isOurs() then return false end
    if KANTO then return Native.screen ~= "data" end
    local s = Native.active()
    return s and s.fn == "mainInput" and not s.pal:fadeActive()
  end
  local function nativeEntry()
    if isOurs() then return false end
    if KANTO then return Native.screen == "data" and Native.selectedSpecies end
    local s = Native.active()
    return s and s.fn == "infoInput" and Native.speciesOf(s.info.dexNum)
  end

  local function open(onClose)
    Screens.get("pokedex", session).show(session.dex, { session = session, onClose = onClose })
    U.wait(4)
  end
  local function chooseFirst()
    for _ = 1, 40 do
      if roster():species() == ids[1] then break end
      press("right")
    end
    check(roster():species() == ids[1], "the cursor gets to " .. MONS[1])
    press("a")
    check(screen().swipe and screen().swipe.opening, "A: the cover slides off")
    return check(untilTrue(onEntry, 200), "to the entry")
  end

  local function cover()
    open()
    check(onCover(), "the Pokedex opens closed")
    check(roster().caught == 2 and #roster().list == (KANTO and 151 or 202),
      "the region's: " .. #roster().list .. ", " .. roster().caught .. " caught")
    check(#screen().view.filters == 3, "no National yet")
    press("a")
    check(onCover(), "A on one not seen stays")
    press("down", 5)
    check(roster().at == 41 and roster().top == 2, "DOWN five times: the list scrolls")
    U.hold(game, "up", 40)
    U.wait(4)
    check(roster().at == 1 and roster().top == 0, "UP held: back to the first")
    press("left")
    check(roster().at == 1, "LEFT on the first stays")
  end

  local function filters()
    press("start")
    check(screen().filter == 1, "START: the filters")
    press("right", 2)
    check(#roster().list == 2, "CAUGHT: 2")
    press("right")
    check(#roster().list == (KANTO and 149 or 200), "MISSING: the rest")
    press("left", 2)
    press("down")
    while roster():label("type") ~= "WATER" do press("right") end
    shot("filter")
    check(#roster().list == 2, "SEEN and WATER: " .. #roster().list)
    press("down")
    press("right", 13)
    press("b")
    check(not screen().filter and isOurs(), "B: the panel closes, the Pokedex does not")
    check(roster():label("letter") == "M" and #roster().list == (KANTO and 0 or 2), "and letter M")
    shot("filtered")
    press("start")
    press("select")
    check(#roster().list == (KANTO and 151 or 202), "SELECT clears them")
    press("a")
  end

  local function leaving()
    press("b")
    check(untilTrue(onCover, 200) and roster():species() == ids[2], "B: the cover, on the last one shown")
    press("select")
    check(untilTrue(nativeList, 900), "SELECT there: the game's own Pokedex")
    shot("original")
    press("b")
    if not check(untilTrue(onCover, 900) and roster():species() == ids[2], "B: the cover again") then return end
    press("b")
    check(untilTrue(function() return closed end, 200) and not Stack.has("adv_pokedex"), "B: closed")
    open()
    check(roster():species() == ids[2], "opened again, it is where it was")
    press("b")
  end

  -- As the game's story does.
  local function giveNational()
    local profile = require("src.core.game3.profile").active()
    local rule, C = profile.dex.national, require("src.core.game3.constants").of(profile.id)
    Dex.enableNational(session)
    Flags.setFlag(Space.getStore(), nil, C:require("flags", rule.flag), true)
    Flags.setVar(Space.getStore(), nil, C:require("vars", rule.var), rule.value)
  end

  -- Two Pokedexes: with WILD on NATIONAL, or once the game gives the second.
  local function national()
    if wild then
      wild.setOption("wild", "national")
    else
      open()
      check(#roster().values.dex == 1, "without Advance Wild, one Pokedex")
      Stack.clear()
      giveNational()
    end
    open()
    check(#roster().values.dex == 2, "with the National one: two Pokedexes")
    if KANTO then
      -- L and R are the help's there.
      press("start")
      press("right")
      press("b")
    else
      press("r")
    end
    check(#roster().list == 386 and roster():species() == ids[2], "the other one: the 386, on the same Pokemon")
    shot("national")
    press("a")
    untilTrue(onEntry, 200)
    check(view().number == Pokemon.national(ids[2]), "with its National number")
    press("select")
    check(untilTrue(nativeEntry, 900) == true and nativeEntry() == ids[2], "SELECT works there too")
    press("b")
    check(untilTrue(onEntry, 900), "and comes back")
    Stack.clear()
    if wild then wild.setOption("wild", "region") end
  end

  -- The boot: a new game, on the field.
  untilTrue(function() return game.phase == "boot" and game.boot end)
  game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
  if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end), "a new game") then
    return finish()
  end
  U.wait(60)
  session, exports, wild = Runtime.getSession(), game.mods.exports.adv_pokedex, game.mods.exports.adv_wild
  for i, name in ipairs(MONS) do ids[i] = Pokemon.speciesFromName(name) end
  for i = 1, 3 do Dex.setSeen(session.dex, ids[i]) end
  for i = 1, 2 do Dex.setCaught(session.dex, ids[i]) end

  cover()
  filters()
  Stack.clear()
  open(function() closed = true end)
  shot("cover")

  -- The tabs.
  if not chooseFirst() then return finish() end
  check(view().species == ids[1] and view().tab == "INFO", "it is " .. MONS[1] .. "'s, on INFO")
  check(#view().page().lines >= 2 and #view().page().lines <= 7, "its text fits: " .. #view().page().lines .. " lines")
  shot("info")
  for _, tab in ipairs({ "WHERE", "STATS", "EVO", "MOVES" }) do
    press("right")
    check(view().tab == tab, "RIGHT: " .. tab)
    shot(tab:lower())
  end
  check(view().top == 0 and #view().page() > 8, "its moves take more than a page")
  local movesets = game.mods.exports.adv_movesets
  local learns = (movesets and movesets.lineMoves or Pokemon.learnset)(ids[1])
  check(#view().page() == #learns, ("all it learns by level: %d, its own list %d"):format(
    #view().page(), #Pokemon.learnset(ids[1])))
  press("a")
  check(view().top == 8, "A: the next page")
  shot("moves2")
  press("right")
  check(view().tab == "INFO", "RIGHT goes round")
  press("left", 4)
  check(view().tab == "WHERE", "LEFT, back to WHERE")
  local how = view().page()
  check(how[#how].icon == "evolve" and how[#how].name:find("EVOLVE") and how[#how].note:find("LV 36"),
    "WHERE says who it evolves from: " .. how[#how].name .. ", " .. how[#how].note)

  -- The list, SELECT and B.
  press("up")
  check(view().species == ids[1], "UP on the first one stays")
  press("down", 2)
  check(view().species == ids[3] and view().tab == "WHERE", "DOWN twice, on the same tab")
  press("right")
  check(view().locked(), "STATS waits for the catch")
  shot("seen")
  press("left", 2)
  check(view().page().height == "?????", "and so does INFO")
  press("down")
  check(view().species == ids[3], "the ones not seen are left out")
  press("select")
  check(untilTrue(nativeEntry, 900) and nativeEntry() == ids[3], "SELECT: the game's own entry of the same one")
  shot("original-entry")
  press("b")
  check(untilTrue(onEntry, 900) and view().species == ids[3] and view().tab == "INFO", "B: ours, where it was")
  press("up")
  leaving()
  national()

  -- DEX STYLE on GAME.
  exports.setOption("dexStyle", "game")
  open()
  check(untilTrue(nativeList, 900), "DEX STYLE on GAME: the game's own Pokedex")
  exports.setOption("dexStyle", "device")
  Stack.clear()

  -- Adds to `wide` the texts of `row` too long for the page.
  local function measure(row, wide)
    for _, text in ipairs({ row.name, row.note or "" }) do
      if Font.measure(text, { small = true }) > 124 then wide[text] = true end
    end
    -- Beside a sun or a moon: the notebook's and the dark case's lines.
    local levels = row.side and ("LV %d-%d"):format(row.min, row.max)
    if levels and Font.measure(row.name .. levels, { small = true }) > 125 then wide[row.name .. levels] = true end
  end

  -- The species of the National Pokedex with no way (all of them, or only
  -- the region's), how many rows say WILD or the hour put them there, and
  -- whether every row fits.
  local function readWhere(mode, all)
    local missing, added, wide = {}, 0, {}
    for nat = 1, 386 do
      local species = Pokemon.speciesFromNational(nat)
      local rows = exports.where(species)
      if #rows == 0 and (all or Dex.inRegional(species)) then missing[#missing + 1] = Pokemon.name(species) end
      for _, row in ipairs(rows) do
        measure(row, wide)
        if row.guest or row.side then added = added + 1 end
      end
    end
    local list = {}
    for text in pairs(wide) do list[#list + 1] = text end
    check(#list == 0, mode .. ": every row fits: " .. table.concat(list, " / "))
    return missing, added
  end

  -- WHERE knows something about each species the mode gives.
  local function withWild()
    for _, mode in ipairs({ "region", "national" }) do
      wild.setOption("wild", mode)
      local missing = readWhere(mode, mode == "national")
      check(#missing == 0, mode .. ": every species has a way: " .. table.concat(missing, " "))
    end
  end

  -- And alone, only what the game itself has.
  local function withoutWild()
    local missing, added = readWhere("alone", false)
    check(added == 0, "without Advance Wild: no guests, legendaries of ours or hours")
    check(#missing > 0 and #missing < 60, "the region's that this version lacks have none: " .. #missing)
  end

  local function evolving()
    local rows = exports.where(Pokemon.speciesFromName("ALAKAZAM"))
    local note = rows[#rows].note
    check(note == (game.mods.exports.adv_evos and "LV 37" or "TRADE"), "KADABRA evolves: " .. note)
  end

  if wild then withWild() else withoutWild() end
  evolving()
  finish()
end
