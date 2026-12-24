-- Driver: WILD on REGION in the real game (tools/driver.sh), and the
-- coverage report.
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_dex/tests/drivers/wild.lua
--
-- Rolls thousands of encounters through the engine (steps, Sweet Scent and
-- rods) and counts the guests, checks the Pokedex's AREA page, and lists the
-- species of the regional Pokedex that one save still cannot get.
-- Writes guests-<wild>-<version>.tsv (every map's guests and their real odds) and a
-- screenshot to SHOT_DIR.  Prints PASS/FAIL lines and quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"

-- A map with guests in this version, its guest and the rod's.
local SAMPLE = {
  ruby = { map = "ROUTE114", guest = "SEVIPER", rodMap = "SAFARI_ZONE_NORTHWEST", rodGuest = "REMORAID" },
  sapphire = { map = "ROUTE114", guest = "ZANGOOSE", rodMap = "SAFARI_ZONE_NORTHWEST", rodGuest = "REMORAID" },
  emerald = { map = "ROUTE114", guest = "ZANGOOSE", rodMap = "ROUTE111" },
  firered = { map = "ROUTE5", guest = "BELLSPROUT", rodMap = "PALLET_TOWN", rodGuest = "STARYU" },
  leafgreen = { map = "ROUTE5", guest = "ODDISH", rodMap = "PALLET_TOWN", rodGuest = "SHELLDER" },
}
-- Given by the game's code or by a character's trade, not by a script the
-- report can read.
local GIVEN = KANTO and "BULBASAUR HITMONLEE PORYGON EEVEE RAIKOU FARFETCHD LICKITUNG MR_MIME JYNX"
  or "TREECKO FEEBAS"
-- The roaming one and the event islands', whose scripts name them in ways the
-- report cannot read; with NATIONAL the second list too.
local ISLANDS = {
  emerald = { "LATIAS LATIOS DEOXYS", "LUGIA HO_OH MEW" },
  ruby = { "LATIAS LATIOS", "" },
  sapphire = { "LATIAS LATIOS", "" },
}
-- Waiting for Kanto's legendaries.
local LATER = {}
if KANTO then
  for name in ("MEW ENTEI SUICUNE LUGIA HO_OH CELEBI REGIROCK REGICE REGISTEEL "
    .. "GROUDON KYOGRE RAYQUAZA LATIAS LATIOS JIRACHI DEOXYS"):gmatch("%S+") do LATER[name] = true end
end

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
  local Pokemon = require("src.core.game3.pokemon")
  local Encounters = require("src.core.game3.encounters")
  local Guests = require("mods.adv_dex.src.Guests")
  local id = Pokemon.speciesFromName
  local session, exports
  local sample = SAMPLE[VERSION]

  local function header(name) return Encounters.tableFor(name) end
  local function guestsOf(name)
    local h = header(name)
    return h and exports.guests()[h.mapGroup .. ":" .. h.mapNum]
  end

  -- Share of `rolls` that are not the map's own, and how often each came.
  local function count(rolls, own, roll)
    local met, guests, seen = 0, 0, {}
    for _ = 1, rolls do
      local enc = roll()
      if enc then
        met = met + 1
        local sp = tonumber(enc.species)
        seen[sp] = (seen[sp] or 0) + 1
        if not own[sp] then guests = guests + 1 end
      end
    end
    return met > 0 and guests / met or 0, seen, met
  end
  local function ownOf(slots, from, to)
    local own = {}
    for i = from, to do own[slots[i].species] = true end
    return own
  end

  local function rolls()
    local h = header(sample.map)
    local slots, own = h.land.slots, ownOf(h.land.slots, 1, 12)
    local function sweet() return Encounters.rollSweetScent(sample.map, "land") end
    local share, seen, met = count(6000, own, sweet)
    check(met == 6000 and share > 0.22 and share < 0.28,
      ("%s: %.1f%% guests (25%%)"):format(sample.map, share * 100))
    check((seen[id(sample.guest)] or 0) > 0, sample.guest .. " met there")
    check(h.land.slots == slots, "the game's table is back")
    exports.setOption("wild", "game")
    check(count(3000, own, sweet) == 0, "GAME: no guests")
    exports.setOption("wild", "region")
    if sample.rodGuest then
      local fish = header(sample.rodMap).fishing.slots
      local function cast() return Encounters.rollFishing(sample.rodMap, 2) end
      local rod, caught = count(4000, ownOf(fish, 6, 10), cast)
      check(rod > 0.2 and rod < 0.3 and (caught[id(sample.rodGuest)] or 0) > 0,
        ("%s, super rod: %.1f%% guests"):format(sample.rodMap, rod * 100))
    end
  end

  -- Real steps: the player's map is the sample, the grass is under foot.
  local function steps()
    local own = ownOf(header(sample.map).land.slots, 1, 12)
    local share, _, met = count(20000, own, function()
      return Encounters.onStep(sample.map, "land", { behavior = 2, terrain = "land" })
    end)
    check(met > 300 and share > 0.18 and share < 0.32, ("steps: %d encounters, %.1f%% guests"):format(met, share * 100))
  end

  local function areaPage()
    local shown
    if KANTO then
      local PokedexData = require("src.core.game3.pokedex_data")
      shown = function() return #PokedexData.getWildAreasForSpecies(id(sample.guest)) end
    else
      local Area = require("src.ui.game3.rse.pokedex_area")
      local tables = require("src.ui.game3.rse.mapsec").readLua("encounters.lua")
      local groups = { towns = 0, dungeons = 24, special = 26 }
      local ctx = {
        encounters = tables, groups = groups, NONE = 9999,
        mapsecOf = function(g, n) return g * 100 + n end,
        correct = function(sec) return sec end, flag = function() return true end,
      }
      shown = function() return #Area.findMapsWithMon(id(sample.guest), ctx).overworld end
    end
    local with = shown()
    exports.setOption("wild", "game")
    local without = shown()
    exports.setOption("wild", "region")
    if KANTO then
      exports.setOption("wild", "national")
      local far = #require("src.core.game3.pokedex_data").getWildAreasForSpecies(id("POOCHYENA"))
      exports.setOption("wild", "region")
      check(far == 1, "AREA of POOCHYENA on NATIONAL: " .. far .. " place")
    end
    check(with > without, ("AREA of %s: %d places, %d without WILD"):format(sample.guest, with, without))
  end

  -- The sample guest's AREA page, opened with the pad.
  local function shot()
    local Dex = require("src.core.game3.dex")
    local species = id(sample.guest)
    Dex.setSeen(session.dex, species)
    Dex.setCaught(session.dex, species)
    local screen = require("src.ui.game3.screens").get("pokedex", session)
    screen.show(session.dex, { session = session, mode = "kanto" })
    local function press(key, times, rest)
      for _ = 1, times or 1 do U.tap(game, key); U.wait(rest or 60) end
    end
    U.wait(120)
    if KANTO then press("a") end
    press("down", (KANTO and species or Dex.regionalNumber(species, VERSION)) - 1, 20)
    press("a", 1, 240)
    if VERSION == "ruby" or VERSION == "sapphire" then press("right") end
    press("a", 1, 240)
    U.shot(game, SHOTS .. "/" .. VERSION .. "-area.png")
    U.wait(2)
  end

  -- The guests' table, each with its real odds among all the encounters.
  local function report(wild)
    local out = {}
    local byId = {}
    for name, h in pairs(Encounters._tables) do
      if h.mapGroup and not name:find(":") then
        local key = h.mapGroup .. ":" .. h.mapNum
        if not byId[key] or #name < #byId[key].name then byId[key] = { name = name, header = h } end
      end
    end
    for key, fields in pairs(exports.guests()) do
      for _, area in ipairs(Guests.AREAS) do
        local slots, own = fields[area.field], byId[key].header[area.field]
        local odds, low, high = {}, {}, {}
        for i = area.from, area.from + #area.odds - 1 do
          local slot = slots and slots[i]
          if slot and slot ~= own.slots[i] then
            local sp = slot.species
            odds[sp] = (odds[sp] or 0) + area.odds[i - area.from + 1] / 4
            low[sp] = math.min(low[sp] or 100, slot.minLevel)
            high[sp] = math.max(high[sp] or 1, slot.maxLevel)
          end
        end
        for sp, share in pairs(odds) do
          out[#out + 1] = ("%s\t%s\t%s\t%s\t%.2f\t%d-%d"):format(byId[key].name, key, area.key,
            Pokemon.keyName(sp), share, low[sp], high[sp])
        end
      end
    end
    table.sort(out)
    local file = assert(io.open(("%s/guests-%s-%s.tsv"):format(SHOTS, wild, VERSION), "w"))
    file:write(table.concat(out, "\n"), "\n")
    file:close()
  end

  -- Altering Cave's other tables only come with an event of the time.
  local function eachSlot(node, found)
    if type(node) ~= "table" then return end
    if type(node.species) == "number" and node.minLevel then found[node.species] = true; return end
    for key, child in pairs(node) do
      if key ~= "variants" then eachSlot(child, found) end
    end
  end

  -- Everything one save meets or is given, before evolving and breeding.
  local function sources()
    local found = {}
    eachSlot(Encounters._tables, found)
    eachSlot(exports.guests(), found)
    local islands, national = ISLANDS[VERSION] or { "", "" }, exports.option("wild") == "national"
    local given = GIVEN .. " " .. islands[1] .. " " .. (national and islands[2] or "")
    for name in given:gmatch("%S+") do found[id(name)] = true end
    for _, spot in ipairs(exports.legends()) do found[id(spot.name)] = true end
    for _, rows in pairs(require("src.core.game3.scripting.space").ensureBundle().scripts) do
      for _, row in ipairs(type(rows) == "table" and rows or {}) do
        if type(row) == "table" and (row.op == "givemon" or row.op == "giveegg" or row.op == "setwildbattle") then
          local sp = tonumber(row.species or row[1])
          if sp and Pokemon.keyName(sp) then found[sp] = true end
        end
      end
    end
    return found
  end

  -- Evolutions (TRADE EVOS on) and breeding, until nothing new comes out.
  local function closure(found)
    local parents = {}
    for sp = 1, 411 do
      for _, row in ipairs(Pokemon.evolutions(sp)) do parents[row.target] = sp end
    end
    local grew = true
    while grew do
      grew = false
      for sp = 1, 411 do
        if found[sp] then
          local near = { parents[sp] }
          for _, row in ipairs(Pokemon.evolutions(sp)) do near[#near + 1] = row.target end
          for _, other in ipairs(near) do
            if other > 0 and not found[other] then found[other], grew = true, true end
          end
        end
      end
    end
    return found
  end

  local function inDex(sp, wild)
    if wild == "national" then return true end
    if KANTO then return sp <= 151 end
    return require("src.core.game3.dex").inRegional(sp, VERSION)
  end

  -- What one save cannot get of the Pokedex WILD aims at.
  local function coverage(wild)
    exports.setOption("wild", wild)
    report(wild)
    local found, missing, later, all = closure(sources()), {}, {}, 0
    for sp = 1, 411 do
      -- 252 to 276 are the ROM's empty slots.
      local name = (sp < 252 or sp > 276) and Pokemon.keyName(sp)
      if name and found[sp] then all = all + 1 end
      if name and not found[sp] and inDex(sp, wild) then table.insert(LATER[name] and later or missing, name) end
    end
    print(("REPORT %s, %s: %d species in one save; left for the legendaries: %s"):format(VERSION, wild, all,
      table.concat(later, " ")))
    check(#missing == 0,
      wild .. ": complete but for them: " .. (missing[1] and table.concat(missing, " ") or "yes"))
    exports.setOption("wild", "region")
  end

  local ok, err = xpcall(function()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end),
      "field reached") then return end
    U.wait(120)
    session, exports = Runtime.getSession(), game.mods.exports.adv_dex
    session.party = {}
    require("src.core.game3.party").giveMon(session, 25, 5)
    local maps = 0
    for _ in pairs(exports.guests()) do maps = maps + 1 end
    check(guestsOf(sample.map) ~= nil, maps .. " maps with guests")
    rolls()
    steps()
    areaPage()
    coverage("region")
    coverage("national")
    shot()
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  finish()
end
