-- Driver: the debug menu's Advance Dex page in the real game
-- (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_debug/tests/drivers/dex.lua
--
-- With the pad: an option of each kind, the guests, a shiny one, the chain,
-- the models, the caught ones and the items, each read back from the game;
-- then every legendary: gone to, met, caught, and brought back.
-- Screenshots go to SHOT_DIR.  Prints PASS/FAIL lines and quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
local PREFIX = KANTO and "FR_" or ({ emerald = "EM_", ruby = "RU_", sapphire = "SA_" })[VERSION]
local ROUTE = PREFIX .. (KANTO and "ROUTE_5" or "ROUTE102")
local ISLAND = KANTO and "FLAG_FOUGHT_LUGIA" or VERSION == "emerald" and "FLAG_CAUGHT_LUGIA" or 206

local U = require("tests.drivers.util")
local Bag = require("src.core.game3.bag")
local Battle = require("src.core.game3.battle")
local Bridge = require("src.core.game3.battle_bridge")
local Dex = require("src.core.game3.dex")
local Encounters = require("src.core.game3.encounters")
local Flags = require("src.core.game3.scripting.flags")
local Map = require("src.core.game3.map")
local Objects = require("src.core.game3.objects")
local Pokemon = require("src.core.game3.pokemon")
local Runtime = require("src.core.game3.runtime")
local Space = require("src.core.game3.scripting.space")
local Warp = require("src.core.game3.warp")

return function(game)
  local fails, checks = 0, 0
  local debug, menu, dex, shiny, evos, session
  local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print((cond and "PASS " or "FAIL ") .. VERSION .. ": " .. msg)
    return cond
  end
  local function press(key) U.tap(game, key); U.wait(4) end
  local function shot(name) U.still(game, ("%s/%s-dex-%s.png"):format(SHOTS, VERSION, name)) end
  local function untilTrue(fn, limit)
    for _ = 1, limit or 1500 do
      if fn() then return true end
      U.wait(1)
    end
    return false
  end

  local function boot()
    assert(untilTrue(function() return game.phase == "boot" and game.boot end), "boot not reached")
    local all = game.mods.exports
    debug = all.adv_debug
    dex = require("mods.adv_debug.src.DexMods").exports(function(id) return { exports = all[id] } end)
    shiny, evos = all.adv_shiny, all.adv_evos
    menu = assert(debug, "adv_debug is not loaded").menu
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    assert(untilTrue(function() return Runtime.getSession() and game.phase == "field" end), "field not reached")
    U.wait(120)
    session = Runtime.getSession()
    require("src.core.game3.party").giveMon(session, Pokemon.speciesFromName("METAGROSS"), 80)
  end
  local function arrive(id)
    local there = untilTrue(function() return Map.current == id and Objects._mapId == id and not Warp.isBusy() end)
    U.wait(60)
    return there
  end

  -- ------------------------------------------------------------- the pad
  local function rowAt(label)
    for i, row in ipairs(menu:top().rows) do if row.label == label then return row, i end end
  end
  local function choose(label)
    local page = menu:top()
    for _ = 1, #page.rows do
      if page.rows[page.index].label == label then break end
      press("down")
    end
    check(page.rows[page.index] and page.rows[page.index].label == label, "the pad reaches " .. label)
    press("a")
  end
  local function openPage(tab)
    menu:open()
    choose("Advance Dex")
    if menu:top().tab ~= tab then press("select") end
  end
  local function close() while menu:top() do press("b") end end

  -- ----------------------------------------------------------- the parts
  local function options()
    openPage(1)
    shot("options")
    choose("WILD")
    shot("values")
    choose("NATIONAL")
    choose("DEXNAV CALL")
    check(dex.option("wild") == "national" and dex.option("dexnavCall") == "off", "two options changed")
    choose("DEXNAV CALL")
    close()
  end

  -- Whether `species` is one of the route's own.
  local function native(species)
    for _, slot in ipairs(Encounters.tableFor(ROUTE).land.slots) do
      if slot.species == species then return true end
    end
    return false
  end
  local function guestShare()
    local guests, all = 0, 0
    for _ = 1, 4000 do
      local found = Encounters.rollSweetScent(ROUTE)
      local species = type(found) == "table" and (found.species or found.id)
      if species then
        all = all + 1
        if not native(species) then guests = guests + 1 end
      end
    end
    return guests / math.max(1, all), all
  end
  local function goToRoute()
    local Landing = require("mods.adv_debug.src.Landing")
    debug.world.warp(ROUTE, Landing.find(debug.world.ground(ROUTE)))
    return arrive(ROUTE)
  end
  local function wildOnes()
    check(goToRoute(), "on a route")
    local share, all = guestShare()
    check(all > 1000 and share > 0.15 and share < 0.35, ("guests in %.2f of %d"):format(share, all))
    openPage(2)
    choose("Guests on every encounter")
    choose("Next wild one shiny")
    shot("tests")
    close()
    -- TIME OF DAY may put one of the route's own in a guest's place.
    dex.setOption("timeOfDay", "off")
    check(guestShare() == 1, "guests in every one")
    dex.setOption("timeOfDay", "on")
  end

  local function fight(species, result)
    Bridge.startWild(Runtime._mod, game, { species = species, level = 5 }, {})
    check(untilTrue(function() return Battle.isActive() end), "a battle")
    local foe = Battle.getState().foeParty[1]
    local isShiny, ivs = Pokemon.isShiny(foe), foe.ivs
    Bridge.finishPending(result)
    untilTrue(function() return not Battle.isActive() end)
    U.wait(60)
    return isShiny, ivs
  end
  local function shinyAndChain()
    shiny.setOption("shinyOdds", "game")
    local species = dex.tests.species()[1]
    check(fight(species, "run") == true, "the next one is shiny")
    check(not shiny.tests.shiny.shiny, "only that one")
    openPage(2)
    choose("DexNav's chain")
    choose(Pokemon.name(species))
    for _ = 1, 2 do press("right") end
    shot("chain-number")
    press("a")
    shot("chain")
    close()
    check(dex.tests.chain(species) == 20, "a chain of 20")
    local _, ivs = fight(species, "win")
    local best = 0
    for _, iv in pairs(ivs or {}) do if iv == 31 then best = best + 1 end end
    check(best >= 3, "with its three best IVs: " .. best)
    check(dex.tests.chain(species) == 21, "and it goes on")
  end

  local function belongings()
    openPage(2)
    choose("Pokedex models")
    choose("NOTEBOOK")
    check(Bag.has(session.bag, 900, 1) and dex.tests.hasModel("notebook"), "the notebook is in the bag")
    shot("models")
    choose("NOTEBOOK")
    check(not Bag.has(session.bag, 900, 1) and not dex.tests.hasModel("notebook"), "and out of it")
    press("b")
    choose("Caught, from the first")
    for _ = 1, 6 do press("right") end
    shot("caught")
    press("a")
    check(Dex.countCaught(session.dex, "national") >= 60, "sixty or more caught")
    choose("Evolution items")
    for _, id in ipairs(evos.tests.evoItems) do
      if not Bag.has(session.bag, id, 1) then check(false, "no item " .. id) end
    end
    check(rowAt("Evolution items").value == "12 of 12", "the evolution items")
    shot("items")
    close()
  end

  local function standing(spot)
    for _, def in ipairs(Objects.runtimeByMap[dex.tests.legendMap(spot)] or {}) do
      if def.scriptKey == "adv_wild:legends:" .. spot.name then return true end
    end
    return false
  end
  local function meet(spot, picture)
    openPage(2)
    choose("Go to a legendary")
    if picture then shot("legends") end
    local wanted
    for i, one in ipairs(dex.legends()) do if one.name == spot.name then wanted = menu:top().rows[i].label end end
    choose(wanted)
    check(menu:top() == nil and arrive(dex.tests.legendMap(spot)), "goes to " .. spot.name)
    check(standing(spot), spot.name .. " is there, with no badges")
    U.wait(200)
    if picture then shot("legend") end
    U.tap(game, "a")
    if not check(untilTrue(function() return Battle.isActive() end), spot.name .. ": the battle") then return end
    local foe = Battle.getState().foeParty[1]
    check((foe.species or foe.speciesId) == Pokemon.speciesFromName(spot.name), "with it")
    Bridge.finishPending("catch")
    untilTrue(function() return not Battle.isActive() and not Space.getVm():isRunning() end)
    U.wait(60)
    check(not standing(spot), spot.name .. " leaves once caught")
  end
  local function legends()
    local spots = dex.legends()
    for i, spot in ipairs(spots) do meet(spot, i == 1) end
    meet(spots[1])
    local store, flag = Space.getStore(), tonumber(ISLAND) or Flags.active().IDS[ISLAND]
    Flags.setFlag(store, nil, flag, true)
    openPage(2)
    choose("Bring every legendary back")
    shot("back")
    close()
    check(not Flags.getFlag(store, nil, flag), "the islands' are back")
    goToRoute()
    for _, spot in ipairs(spots) do check(standing(spot), spot.name .. " is back") end
  end

  local ok, err = xpcall(function()
    boot()
    options()
    wildOnes()
    shinyAndChain()
    belongings()
    legends()
  end, function(e) return _G.debug.traceback(tostring(e), 2) end)
  if not ok then check(false, tostring(err)) end
  print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
