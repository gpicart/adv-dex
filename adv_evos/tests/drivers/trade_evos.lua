-- Driver: TRADE EVOS in the real game (tools/driver.sh), with the pad.
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_evos/tests/drivers/trade_evos.lua
--
-- One Pokemon and one item at a time: opens the bag, uses the item on it and
-- watches the evolution.  A Rare Candy brings the trade evolutions to 37.
-- Then the same with TRADE EVOS on OFF, and FireRed and LeafGreen's stop at
-- species 151.  Screenshots go to SHOT_DIR.  Prints PASS/FAIL lines and
-- quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
local RARE_CANDY = 68
local NATIONAL_FLAG = 0x840 -- FireRed and LeafGreen's FLAG_SYS_NATIONAL_DEX

-- { species, level, item, what it becomes }
local BY_ITEM = {
  { "ONIX", 20, 199, "STEELIX" }, { "SCYTHER", 20, 199, "SCIZOR" },
  { "POLIWHIRL", 26, 187, "POLITOED" }, { "SLOWPOKE", 20, 187, "SLOWKING" },
  { "SEADRA", 33, 201, "KINGDRA" }, { "PORYGON", 20, 218, "PORYGON2" },
  { "CLAMPERL", 20, 192, "HUNTAIL" }, { "CLAMPERL", 20, 193, "GOREBYSS" },
}
local BY_LEVEL = {
  { "KADABRA", 36, RARE_CANDY, "ALAKAZAM" }, { "MACHOKE", 36, RARE_CANDY, "MACHAMP" },
  { "GRAVELER", 36, RARE_CANDY, "GOLEM" }, { "HAUNTER", 36, RARE_CANDY, "GENGAR" },
}
local IN_KANTO = {
  { "EEVEE", 20, 93, "ESPEON" }, { "EEVEE", 20, 94, "UMBREON" }, { "FEEBAS", 36, RARE_CANDY, "MILOTIC" },
}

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
  local function press(key) U.tap(game, key); U.wait(4) end
  local function untilTrue(fn, limit)
    for _ = 1, limit or 1500 do
      if fn() then return true end
      U.wait(1)
    end
    return false
  end
  local function shot(name)
    U.wait(3)
    U.shot(game, SHOTS .. "/" .. VERSION .. "-evos-" .. name .. ".png")
    U.wait(2)
  end

  local Pokemon = require("src.core.game3.pokemon")
  local function name(mon) return Pokemon.keyName(Pokemon.speciesOf(mon)) end

  local Bag, Party, Screens, PartyMenu, Scene, session
  local function load()
    Bag = require("src.core.game3.bag")
    Party = require("src.core.game3.party")
    Screens = require("src.ui.game3.screens")
    PartyMenu = require("src.ui.game3.party_menu")
    Scene = require("src.ui.game3.evolution_scene")
    session = require("src.core.game3.runtime").getSession()
  end

  -- A party of one and a bag with one item, the bag open on it.
  local function setUp(case, held)
    session.party = {}
    Party.giveMon(session, Pokemon.speciesFromName(case[1]), case[2])
    if held then session.party[1].item, session.party[1].heldItem = held, held end
    Bag.add(session.bag, case[3], 1)
    local screen = Screens.get("bag", session)
    screen.show(session, { session = session, pocket = "ITEMS" })
    U.wait(40)
    return screen
  end

  -- USE, the Pokemon, and A until everything is closed or it evolved.
  local function useIt(shots)
    press("a")
    U.wait(8)
    if shots then shot(shots .. "-1-bag") end
    press("a")
    if not untilTrue(function() return PartyMenu.isOpen() end, 200) then return false end
    U.wait(40)
    if shots then shot(shots .. "-2-party") end
    local before = name(session.party[1])
    press("a")
    local seen = false
    for i = 1, 700 do
      seen = seen or Scene.isOpen()
      if name(session.party[1]) ~= before then break end
      if not seen and i % 12 == 0 then press("a") else U.wait(1) end
      if not seen and i > 260 then break end
    end
    if shots and seen then shot(shots .. "-3-evolved") end
    return true
  end

  local function closeAll(screen)
    for _ = 1, 200 do
      if not (Scene.isOpen() or PartyMenu.isOpen() or screen.isOpen()) then break end
      press(Scene.isOpen() and "a" or "b")
    end
    while Bag.has(session.bag, 199, 1) do Bag.remove(session.bag, 199, 1) end
    U.wait(10)
  end

  local function run(case, expected, note, opts)
    opts = opts or {}
    local screen = setUp(case, opts.held)
    local used = useIt(opts.shots)
    local mon = session.party[1]
    local spent = not Bag.has(session.bag, case[3], 1)
    check(name(mon) == expected and (opts.unused or used) and (opts.kept and not spent or not opts.kept and spent),
      ("%s L%d + item %d = %s, item %s%s"):format(case[1], case[2], case[3], tostring(name(mon)),
        spent and "spent" or "kept", note or ""))
    if not spent then Bag.remove(session.bag, case[3], 1) end
    closeAll(screen)
  end

  local function runAll(cases, shots)
    for i, case in ipairs(cases) do run(case, case[4], nil, { shots = shots and i == 1 and shots or nil }) end
  end

  local function whatEvolves()
    runAll(BY_ITEM, "item")
    runAll(BY_LEVEL)
    if KANTO then runAll(IN_KANTO, "eevee") end
    run(BY_ITEM[1], "ONIX", " (Everstone held)", { held = 195, kept = true })
    run({ "ONIX", 20, 187 }, "ONIX", " (wrong item)", { kept = true })
  end

  local function whatDoesNot(exports)
    exports.setOption("tradeEvos", "off")
    run(BY_ITEM[1], "ONIX", " (TRADE EVOS off)", { kept = true, unused = true })
    run(BY_LEVEL[1], "KADABRA", " (TRADE EVOS off)")
    exports.setOption("tradeEvos", "on")
  end

  local ok, err = xpcall(function()
    local Runtime = require("src.core.game3.runtime")
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end),
      "field reached") then return end
    U.wait(120)
    local Message = require("src.ui.game3.message")
    for _ = 1, 120 do
      if Message.isOpen and Message.isOpen() then press("b") else U.wait(1) end
    end
    load()
    if KANTO then
      run(BY_ITEM[1], "ONIX", " (before the National Dex)", { kept = true })
      local store = require("src.core.game3.scripting.space").getStore()
      require("src.core.game3.scripting.flags").setFlag(store, nil, NATIONAL_FLAG, true)
    end
    whatEvolves()
    whatDoesNot(game.mods.exports.adv_evos)
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  finish()
end
