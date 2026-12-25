-- Driver: TIME OF DAY in the real game (tools/driver.sh), with Advance Day's
-- folder beside it or without:
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_wild/tests/drivers/hours.lua [<adv_day>]
--
-- Rolls thousands of encounters by night and by day through the engine on a
-- route, and walks on it.  Without Advance Day, Hoenn goes by its own clock
-- and Kanto must not change.  With the new Pokedex installed, its WHERE too.
-- Prints PASS/FAIL lines and quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
-- The shares, whole day / by day / at night, with WILD on REGION.
local ROUTES = {
  emerald = { "EM_ROUTE101", { WURMPLE = { 45, 68, 22 }, POOCHYENA = { 45, 22, 68 }, ZIGZAGOON = { 10, 10, 10 } } },
  ruby = { "RU_ROUTE101", { WURMPLE = { 45, 50, 25 }, POOCHYENA = { 10, 5, 30 }, ZIGZAGOON = { 45, 45, 45 } } },
  sapphire = { "SA_ROUTE101", { WURMPLE = { 45, 50, 25 }, POOCHYENA = { 10, 5, 30 }, ZIGZAGOON = { 45, 45, 45 } } },
  firered = { "FR_ROUTE_5", { PIDGEY = { 30, 42, 15 }, BELLSPROUT = { 25, 35, 12 }, ODDISH = { 19, 9, 30 },
    MEOWTH = { 26, 13, 42 } } },
  leafgreen = { "FR_ROUTE_5", { PIDGEY = { 30, 46, 15 }, BELLSPROUT = { 19, 29, 9 }, ODDISH = { 25, 12, 37 },
    MEOWTH = { 26, 13, 39 } } },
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
  local Encounters = require("src.core.game3.encounters")
  local Pokemon = require("src.core.game3.pokemon")
  local Runtime = require("src.core.game3.runtime")
  local Rtc = require("src.core.game3.rtc")
  local map, want = ROUTES[VERSION][1], ROUTES[VERSION][2]
  local dex, day

  local function untilTrue(fn, limit)
    for _ = 1, limit or 1500 do
      if fn() then return true end
      U.wait(1)
    end
    return false
  end

  local function setHour(hour)
    if day then return day.setTime(hour) end
    if not KANTO then
      Rtc.calcLocalTimeOffset(Runtime.getSession(), 0, hour, 0, 0)
    end
  end

  -- The share of each species in `rolls` encounters.
  local function shares(roll, rolls)
    local out, met = {}, 0
    for _ = 1, rolls do
      local enc = roll()
      if enc then
        local name = Pokemon.keyName(tonumber(enc.species))
        out[name], met = (out[name] or 0) + 1, met + 1
      end
    end
    for name, n in pairs(out) do out[name] = n * 100 / met end
    return out, met
  end

  local function compare(label, got, column, slack)
    local near, text = true, {}
    for name, row in pairs(want) do
      near = near and math.abs((got[name] or 0) - row[column]) <= slack
      text[#text + 1] = ("%s %.0f (%d)"):format(name, got[name] or 0, row[column])
    end
    check(near, label .. ": " .. table.concat(text, ", "))
  end

  local function sweet() return Encounters.rollSweetScent(map, "land") end
  local function step() return Encounters.onStep(map, "land", { behavior = 2, terrain = "land" }) end

  local function hours()
    local clock = day or not KANTO
    for _, at in ipairs({ { 12, 2 }, { 19, 2 }, { 20, 3 }, { 3, 3 }, { 4, 2 } }) do
      setHour(at[1])
      compare(("at %d:00"):format(at[1]), shares(sweet, 6000), clock and at[2] or 1, 3)
    end
    setHour(23)
    local got, met = shares(step, 40000)
    compare(met .. " encounters walking at night", got, clock and 3 or 1, 6)
    dex.setOption("timeOfDay", "off")
    compare("OFF, at night", shares(sweet, 6000), 1, 3)
    dex.setOption("timeOfDay", "on")
  end

  -- The Pokedex's WHERE: the same shares, for each half of the day.
  local function where(pokedex)
    local clock, place = day or not KANTO, map:match("ROUTE_?%d+"):gsub("ROUTE_?", "ROUTE ")
    for column, hour in ipairs({ "share", "day", "night" }) do
      local got = {}
      for name in pairs(want) do
        for _, row in ipairs(pokedex.where(Pokemon.speciesFromName(name))) do
          if row.name == place and row.icon == "land" then got[name] = row[hour] or row.share end
        end
      end
      compare("WHERE, " .. hour, got, clock and column or 1, 1)
    end
    dex.setOption("timeOfDay", "off")
    local marked = 0
    for name in pairs(want) do
      for _, row in ipairs(pokedex.where(Pokemon.speciesFromName(name))) do
        if row.side then marked = marked + 1 end
      end
    end
    check(marked == 0, "OFF: WHERE has no marks")
    dex.setOption("timeOfDay", "on")
  end

  -- What the lists say of a family's first, they say of all of it.
  local function families()
    local Hours = require("mods.adv_wild.src.Hours")
    local sides, odd, known = Hours.sides(Pokemon.speciesFromName), {}, 0
    for name in (Hours.NIGHT .. " " .. Hours.DAY):gmatch("%S+") do
      if not Pokemon.speciesFromName(name) then odd[#odd + 1] = name .. "?" end
    end
    for species, side in pairs(sides) do
      known = known + 1
      for _, row in ipairs(Pokemon.evolutions(species)) do
        if row.target > 0 and sides[row.target] ~= side then odd[#odd + 1] = Pokemon.keyName(species) end
      end
    end
    check(#odd == 0, known .. " species in the lists, families whole " .. table.concat(odd, " "))
  end

  -- The player's map is the route's own id, as the rolls above.
  local function walk()
    require("src.core.game3.warp").request(Runtime._mod, game, map, 10, 10, "down")
    U.wait(260)
    local asked
    local tableFor = Encounters.tableFor
    Encounters.tableFor = function(id) asked = id; return tableFor(id) end
    Encounters.onStep(Runtime.getSession().map, "land", { behavior = 2, terrain = "land" })
    Encounters.tableFor = tableFor
    check(asked == map, "a step asks for " .. tostring(asked))
    U.shot(game, SHOTS .. "/" .. VERSION .. "-hours.png")
  end

  local ok, err = xpcall(function()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end),
      "field reached") then return end
    U.wait(120)
    dex = game.mods.exports.adv_wild
    day = game.mods.exports.adv_day
    print(VERSION .. (day and ": with" or ": without") .. " Advance Day")
    local session = Runtime.getSession()
    session.party = {}
    require("src.core.game3.party").giveMon(session, 25, 5)
    families()
    hours()
    if game.mods.exports.adv_pokedex then where(game.mods.exports.adv_pokedex) end
    walk()
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
