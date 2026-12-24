-- Driver: the new Pokedex's entry in the real game (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_dex/tests/drivers/dex_entry.lua
--
-- Opens it from the game's own list with the pad, goes through its tabs, the
-- next Pokemon, SELECT and B, and asks WHERE about every species.  Prints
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
  local session, exports
  local ids = {}

  local function press(key, times)
    for _ = 1, times or 1 do U.tap(game, key); U.wait(4) end
  end
  local function shot(name) U.still(game, ("%s/%s-dex-%s.png"):format(SHOTS, VERSION, name)) end
  local function layer() local top = Stack.top(); return top and top.id end
  local function view() return Stack.top().mod.view end
  local function isEntry() return layer() == "adv_dex_entry" end
  local function nativeReady()
    if KANTO then return Native.screen == "ordered_list" end
    local s = Native.active()
    return s and s.fn == "mainInput" and not s.pal:fadeActive()
  end
  local function nativeEntry()
    if isEntry() then return false end
    if KANTO then return Native.screen == "data" and Native.selectedSpecies end
    local s = Native.active()
    return s and s.fn == "infoInput" and Native.speciesOf(s.info.dexNum)
  end
  local function nativeAt()
    if KANTO then
      return require("src.core.game3.pokedex_data").getOrderList(Native.currentOrder, session.dex)[Native.listCursor]
    end
    local s = Native.active()
    return Native.speciesOf(s.list.items[s.selected].dexNum)
  end

  local function openList()
    if not KANTO then Native.lastSelected = 0 end
    Screens.get("pokedex", session).show(session.dex, { session = session, mode = KANTO and "kanto" or nil })
    U.wait(60)
    return check(untilTrue(nativeReady, 600), "the game's list opens")
  end
  local function chooseFirst()
    for _ = 1, 40 do
      if nativeAt() == ids[1] then break end
      press("down")
      untilTrue(nativeReady, 60)
    end
    check(nativeAt() == ids[1], "the cursor gets to " .. MONS[1])
    press("a")
    return check(untilTrue(isEntry, 300), "A opens the new entry")
  end

  -- The boot: a new game, on the field.
  untilTrue(function() return game.phase == "boot" and game.boot end)
  game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
  if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end), "a new game") then
    return finish()
  end
  U.wait(60)
  session, exports = Runtime.getSession(), game.mods.exports.adv_dex
  for i, name in ipairs(MONS) do ids[i] = Pokemon.speciesFromName(name) end
  for i = 1, 3 do Dex.setSeen(session.dex, ids[i]) end
  for i = 1, 2 do Dex.setCaught(session.dex, ids[i]) end

  -- The tabs.
  if not (openList() and chooseFirst()) then return finish() end
  check(view().species == ids[1] and view().tab == "INFO", "it is " .. MONS[1] .. "'s, on INFO")
  check(#view().page().lines >= 2 and #view().page().lines <= 7, "its text fits: " .. #view().page().lines .. " lines")
  shot("info")
  for _, tab in ipairs({ "WHERE", "STATS", "EVO", "MOVES" }) do
    press("right")
    check(view().tab == tab, "RIGHT: " .. tab)
    shot(tab:lower())
  end
  check(view().top == 0 and #view().page() > 8, "its moves take more than a page")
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
  shot("original")
  press("b")
  check(untilTrue(nativeReady, 600) and nativeAt() == ids[3], "B: the game's list, on it")
  press("a")
  check(untilTrue(isEntry, 300) and view().species == ids[3], "A: the new entry again")
  press("up")
  press("b")
  check(untilTrue(nativeReady, 600) and nativeAt() == ids[2], "B: the list, on the last one shown")

  -- DEX STYLE on GAME.
  exports.setOption("dexStyle", "game")
  press("a")
  check(untilTrue(nativeEntry, 900) and nativeEntry() == ids[2], "GAME: the game's own entry")
  exports.setOption("dexStyle", "device")
  Stack.clear()

  -- WHERE knows something about each species the mode gives.
  local Font = require("src.ui.game3.frlg_font")
  for _, mode in ipairs({ "region", "national" }) do
    exports.setOption("wild", mode)
    local missing, wide = {}, {}
    for nat = 1, 386 do
      local species = Pokemon.speciesFromNational(nat)
      local rows = exports.where(species)
      local due = mode == "national" or Dex.inRegional(species)
      if #rows == 0 and due then missing[#missing + 1] = Pokemon.name(species) end
      for _, row in ipairs(rows) do
        for _, text in ipairs({ row.name, row.note or "" }) do
          if Font.measure(text, { small = true }) > 124 then wide[text] = true end
        end
      end
    end
    check(#missing == 0, mode .. ": every species has a way: " .. table.concat(missing, " "))
    local list = {}
    for text in pairs(wide) do list[#list + 1] = text end
    check(#list == 0, mode .. ": every row fits: " .. table.concat(list, " / "))
  end
  finish()
end
