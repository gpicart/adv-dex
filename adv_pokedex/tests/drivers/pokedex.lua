-- Driver: the new Pokedex in the real game (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_pokedex/tests/drivers/pokedex.lua
--
-- With the pad: the cover, its filters, the swipe, the entry's tabs, the next
-- Pokemon and B; and asks WHERE about every species.  With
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

  local function rowKey() return screen().filter.rows[screen().filter.at].key end
  -- The cursor to the `place` of a row, and A.
  local function pick(key, place)
    while rowKey() ~= key do press("down") end
    while screen().filter.place ~= place do press("right") end
    press("a")
  end
  local function typePlace(name)
    for i, def in ipairs(roster().env.typeNames) do if def[2] == name then return i end end
  end

  local function filters()
    press("start")
    check(screen().filter and rowKey() == "show" and #screen().filter.rows == 4, "START: the filters, no National yet")
    pick("show", 3)
    check(#roster().list == 2, "CAUGHT: 2")
    pick("show", 4)
    check(#roster().list == (KANTO and 149 or 200), "MISSING: the rest")
    pick("show", 2)
    pick("type", typePlace("WATER"))
    shot("filter")
    check(#roster().list == 2, "SEEN and WATER: " .. #roster().list)
    pick("letter", 13)
    press("b")
    check(not screen().filter and isOurs(), "B: the filters close, the Pokedex does not")
    check(roster():label("letter") == "M" and #roster().list == (KANTO and 0 or 2), "and letter M")
    shot("filtered")
    press("select")
    check(screen().filter and isOurs(), "SELECT on the list opens them too")
    press("select")
    check(#roster().list == (KANTO and 151 or 202), "and there SELECT clears them")
    pick("order", 5)
    shot("order")
    check(roster().list[1] == ids[1], "HEAVY: the heaviest of the two caught first")
    press("select")
    press("start")
    check(not screen().filter, "START closes them")
  end

  local function leaving()
    press("b")
    check(untilTrue(onCover, 200) and roster():species() == ids[2], "B: the cover, on the last one shown")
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
      check(#screen().filter.rows == 5, "a row for the Pokedexes")
      pick("dex", 2)
      press("b")
    else
      press("r")
    end
    check(#roster().list == 386 and roster():species() == ids[2], "the other one: the 386, on the same Pokemon")
    shot("national")
    press("a")
    untilTrue(onEntry, 200)
    check(view().number == Pokemon.national(ids[2]), "with its National number")
    Stack.clear()
    if wild then wild.setOption("wild", "region") end
  end

  -- Every place with wild Pokemon is on the map, and the likeliest is first.
  local function onMap()
    local atlas, missing, seen = view().atlas, {}, {}
    for nat = 1, 386 do
      for _, row in ipairs(exports.where(Pokemon.speciesFromNational(nat))) do
        if row.share and not seen[row.name] and not atlas:find(row.region, row.name) then
          missing[#missing + 1] = row.name
        end
        seen[row.name] = true
      end
    end
    check(#missing == 0, "every place is on the map: " .. table.concat(missing, ", "))
  end

  -- The map of one that is in many places.
  local function map()
    onMap()
    local common = Pokemon.speciesFromName("TENTACOOL")
    Dex.setSeen(session.dex, common)
    view().show(common)
    local spots = view().spots()
    check(view().onMap() and #spots.region.places > 5 and spots:place().page == 1,
      "TENTACOOL: " .. #spots.region.places .. " places")
    shot("map")
    press("a")
    check(spots.region.at == 2, "A: the next place")
    -- In FireRed and LeafGreen R is the game's help.
    if not KANTO then
      press("r")
      check(spots.region.at == 2 and #spots.regions == 1, "R: nothing in a game with one region")
    end
    press("select")
    check(not view().onMap() and #view().page() > 5, "SELECT: the list")
    press("a")
    check(view().top > 0, "and A its next page")
    shot("list")
    press("select")
    check(view().onMap() and view().spots().region.at == 2, "SELECT: the map again, on the same place")
    view().show(ids[1])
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
  press("select")
  check(view().size and view().compared().picture and view().compared().player > 0, "SELECT: beside the player")
  shot("size")
  press("b")
  check(onEntry() and not view().size, "B: back to INFO")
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
  map()

  -- The list and B.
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
  check(onEntry() and view().species == ids[3] and view().tab == "INFO", "SELECT stays")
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
