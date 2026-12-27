-- Driver: the DexNav's call and chain in the real game (tools/driver.sh).
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_dexnav/tests/drivers/call.lua
--
-- Calls from the card with the pad: on foot, surfing, with a rod and at a
-- rock, and each refusal; then a chain on the called species, its prizes and
-- how it ends.  Prints PASS/FAIL lines, writes screenshots to SHOT_DIR and
-- quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
local PREFIX = KANTO and "FR_" or VERSION == "emerald" and "EM_" or VERSION == "ruby" and "RU_" or "SA_"
-- A map with grass, water and rods; one with rocks to smash; another.
local LAND = KANTO and "FR_ROUTE_6" or PREFIX .. "ROUTE119"
local ROCKS = KANTO and "SEVII_ONE_ISLAND_KINDLE_ROAD" or PREFIX .. "ROUTE111"
local AWAY = KANTO and "FR_ROUTE_5" or PREFIX .. "ROUTE118"
local ROCK_SMASH, OLD_ROD, SQUIRTLE = 249, 262, 7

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
  local Space = require("src.core.game3.scripting.space")
  local Flags = require("src.core.game3.scripting.flags")
  local Battle = require("src.core.game3.battle")
  local Bridge = require("src.core.game3.battle_bridge")
  local Bag = require("src.core.game3.bag")
  local Collision = require("src.core.game3.collision")
  local FieldMoves = require("src.core.game3.field_moves")
  local Map = require("src.core.game3.map")
  local Objects = require("src.core.game3.objects")
  local Party = require("src.core.game3.party")
  local Player = require("src.core.game3.player")
  local Pokemon = require("src.core.game3.pokemon")
  local Breeding = require("src.core.game3.breeding")
  local Stack = require("src.ui.game3.stack")
  local StartMenu = require("src.ui.game3.start_menu")
  local Warp = require("src.core.game3.warp")
  local session, exports

  local function press(key) U.tap(game, key); U.wait(4) end
  local function shot(name) U.still(game, ("%s/%s-call-%s.png"):format(SHOTS, VERSION, name)) end
  local function setFlag(name)
    local id = Flags.active(session).IDS[name]
    if id then Flags.setFlag(Space.getStore(), nil, id, true) end
  end
  local function goTo(map, x, y, facing)
    Warp.request(Runtime._mod, game, map, x or 8, y or 8, facing or "down", {})
    local there = untilTrue(function() return Map.current == map and not Warp.isBusy() end)
    U.wait(200)
    return there
  end
  local function chain() return game.mods.modSave.adv_dexnav.chain end

  -- The card of the first Pokemon of `way`, from the START menu.
  local function openCard(way)
    press("start")
    if not untilTrue(function() return Stack.has("start") end, 300) then return nil end
    for i, entry in ipairs(StartMenu.ENTRIES) do if entry.id == "dexnav" then StartMenu.cursor = i end end
    press("a")
    local top = Stack.top()
    if not (top and top.id == "adv_dexnav") then return nil end
    local screen = top.mod
    for _ = 1, 60 do
      if screen.view.cursor:at().key == way then break end
      press("right")
    end
    press("a")
    return screen
  end
  local function leave()
    for _ = 1, 4 do if Stack.top() then press("b") end end
    U.wait(10)
  end

  -- Ends the running battle and waits for the field.
  local function endBattle(result)
    Bridge.finishPending(result)
    untilTrue(function() return not Battle.isActive() end)
    U.wait(80)
  end

  local function refused(way, why, name)
    local screen = openCard(way)
    if not check(screen, name .. ": the card opens") then return end
    check(screen.view.refusal == why, ("%s: %s"):format(name, tostring(screen.view.refusal)))
    press("a")
    check(not Battle.isActive() and Stack.top() and Stack.top().id == "adv_dexnav", name .. ": A does nothing")
    shot(name)
    leave()
  end

  -- Calls the first of `way`; answers the Pokemon in battle.
  local function called(way, name)
    local screen = openCard(way)
    if not check(screen, name .. ": the card opens") then return end
    local _, row = screen.view.cursor:at()
    shot(name)
    press("a")
    if not check(untilTrue(function() return Battle.isActive() end, 600), name .. ": the battle starts") then return end
    local foe = Battle.getState().foeParty[1]
    check((foe.species or foe.speciesId) == row.species and foe.level >= row.min and foe.level <= row.max,
      ("%s: %s at level %d"):format(name, Pokemon.name(row.species), foe.level))
    check(Stack.top() == nil or not Stack.has("adv_dexnav"), name .. ": the menus are closed")
    return foe, row.species
  end

  local STEPS = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
  -- A dry cell with water next to it, and which way it is.
  local function shore()
    for y = 1, 120 do
      for x = 1, 60 do
        if Collision.inBounds(x, y) and Collision.isWalkable(x, y) and not Collision.isWater(x, y) then
          for facing, step in pairs(STEPS) do
            local wx, wy = x + step[1], y + step[2]
            if Collision.inBounds(wx, wy) and Collision.isWater(wx, wy) then return x, y, facing end
          end
        end
      end
    end
  end
  local function rock()
    for _, id in ipairs(Objects._order) do
      local object = Objects._byId[id]
      local def = object and object.def
      if def and (def.graphicsId or def.gfx) == FieldMoves.GFX_IDS.ROCK_SMASH_ROCK then
        for facing, step in pairs(STEPS) do
          local x, y = object.cellX - step[1], object.cellY - step[2]
          if Collision.isWalkable(x, y) and not Objects.at(x, y) then return x, y, facing end
        end
      end
    end
  end

  local function onLand()
    goTo(LAND)
    local x, y, facing = shore()
    if not check(x, "a shore on " .. LAND) then return end
    refused("land", "NOBODY CAN FIGHT", "no-party")
    Party.giveMon(session, SQUIRTLE, 50)
    goTo(LAND, x, y, facing)
    refused("water", "SURF FIRST", "surf-first")
    refused("old", "NEEDS THIS ROD", "no-rod")
    Bag.add(session.bag, OLD_ROD, 1)
    if called("old", "rod") then endBattle("run") end
    Player.surfing = true
    if called("water", "surf") then endBattle("run") end
    Player.surfing = true
    refused("land", "ONLY ON FOOT", "on-foot")
    Player.surfing = false
  end

  local function atRock()
    goTo(ROCKS)
    local x, y, facing = rock()
    if not check(x, "a rock on " .. ROCKS) then return end
    goTo(ROCKS, x, y, facing)
    refused("rocks", "NEEDS ROCK SMASH", "no-smash")
    session.party[1].moves[1] = ROCK_SMASH
    for i = 1, 8 do setFlag(("FLAG_BADGE%02d_GET"):format(i)) end
    if called("rocks", "rock") then endBattle("run") end
  end

  local function perfectIvs(foe)
    local count = 0
    for _, name in ipairs({ "hp", "atk", "def", "spe", "spa", "spd" }) do
      if foe.ivs[name] == 31 then count = count + 1 end
    end
    return count
  end
  local function knowsEggMove(foe, species)
    local known = {}
    for _, move in ipairs(foe.moves) do known[type(move) == "table" and move.id or move] = true end
    for _, move in ipairs(Pokemon.eggMoves(Breeding.eggSpecies(species)) or {}) do
      if known[move] then return true end
    end
    return false
  end

  local function chained()
    goTo(LAND)
    local species
    for i = 1, 2 do
      local _, who = called("land", "chain-" .. i)
      species = who
      endBattle(i == 1 and "win" or "catch")
      check(chain() and chain().species == species and chain().count == i, "the chain is at " .. i)
    end
    for _, step in ipairs({ { 5, 1 }, { 10, 2 }, { 15, 3 }, { 20, 3 } }) do
      chain().count = step[1]
      local foe = called("land", "chain-" .. step[1])
      if foe then
        check(perfectIvs(foe) >= step[2], ("at %d: %d perfect IVs"):format(step[1], perfectIvs(foe)))
        if step[1] == 20 and Pokemon.eggMoves(Breeding.eggSpecies(species)) then
          check(knowsEggMove(foe, species), "at 20: an egg move")
        end
        endBattle("win")
        check(chain().count == step[1] + 1, "and one more")
      end
    end
    goTo(AWAY)
    check(chain() == nil, "another map ends it")
  end

  -- How many of `n` battles at a chain of 500 are with a shiny one.
  local function countShinies(n)
    local start, shiny = Bridge.start, 0
    Bridge.start = function(_, _, encounter)
      if Pokemon.isShiny({ personality = encounter.personality or 1, otId = session.trainerId,
        otSecretId = Pokemon.playerSecretId(session) }) then shiny = shiny + 1 end
      return true
    end
    game.mods.modSave.adv_dexnav.chain = { species = SQUIRTLE, count = 500, map = Map.current }
    for _ = 1, n do Bridge.startWild(Runtime._mod, game, { species = SQUIRTLE, level = 5 }, {}) end
    Bridge.start = start
    return shiny
  end
  -- With SHINY ODDS at 1/2, one in two alone would be 50 of 100: with seven
  -- more rolls, almost every one.  Without Advance Shiny the seven are at 1 in
  -- 8192: about 34 of 40000.
  local function shinyRolls()
    local odds = game.mods.exports.adv_shiny
    if not odds then
      local shiny = countShinies(40000)
      return check(shiny >= 12 and shiny <= 62, ("a long chain alone: %d shinies of 40000"):format(shiny))
    end
    odds.setOption("shinyOdds", "2")
    local shiny = countShinies(100)
    check(shiny > 90, ("a long chain: %d shinies of 100 with 1/2"):format(shiny))
    odds.setOption("shinyOdds", "game")
  end

  local function off()
    exports.setOption("dexnavCall", "off")
    exports.setOption("dexnavChain", "off")
    goTo(LAND)
    local screen = openCard("land")
    press("a")
    check(screen and not Battle.isActive(), "DEXNAV CALL on OFF: A does nothing")
    check(screen and not screen.view.chain(1), "DEXNAV CHAIN on OFF: no chain on the card")
    shot("off")
    leave()
  end

  local function run()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boots") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    untilTrue(function() session = Runtime.getSession(); return session ~= nil end)
    untilTrue(function() return game.phase == "field" end)
    exports = game.mods.exports.adv_dexnav
    setFlag("FLAG_SYS_POKEDEX_GET")
    setFlag("FLAG_SYS_POKEMON_GET")
    onLand()
    atRock()
    chained()
    shinyRolls()
    off()
  end

  run()
  finish()
end
