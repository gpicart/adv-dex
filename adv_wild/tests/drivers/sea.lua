-- Driver: WILD with Kanto and Hoenn in one game.  From a checkout of
-- gpicart/adv-across-the-sea beside this one:
--
--   EMERALD_ROM=<path> FIRERED_ROM=<path> tools/driver.sh ../adv-dex/adv_wild/tests/drivers/sea.lua ../adv-dex/adv_wild
--
-- Each region's maps have its own guests, one save still gets the 386, and
-- the legendaries and the sailors stand in the region they belong to.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)")
local Kit = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_across_the_sea/tests/drivers/kit.lua")
local Coverage = dofile(HERE .. "coverage.lua")
local M, check, equal = Kit.M, Kit.check, Kit.equal

local MYSTIC, AURORA, EON, OLD_MAP = 370, 371, 275, 376
-- What the report cannot read: both games' gifts and trades, who roams, and
-- the islands'.
local GIVEN = "BULBASAUR HITMONLEE PORYGON EEVEE FARFETCHD LICKITUNG MR_MIME JYNX TREECKO FEEBAS "
  .. "LATIAS LATIOS DEOXYS LUGIA HO_OH RAIKOU ENTEI SUICUNE"

local Encounters, Pokemon, wild, regions
-- What Route 5 is missing: BELLSPROUT with FireRed's Kanto, ODDISH with
-- LeafGreen's.
local lent

-- Johto open has a story of its own for CELEBI.
local function hasJohto() return Kit.hasJohto ~= nil and Kit.hasJohto() end

local function start()
  Encounters, Pokemon = require("src.core.game3.encounters"), require("src.core.game3.pokemon")
  local exports = Kit.game.mods.exports
  wild, regions = exports.adv_wild, {}
  for _, region in ipairs(exports.adv_across_the_sea.regions()) do regions[region.id] = region end
  M.Party.giveMon(Kit.session(), Pokemon.speciesFromName("RATTATA"), 60)
end

local function guestsOn(map)
  local header, out = Encounters.tableFor(map), {}
  local fields = wild.guestsOf(header)
  for field, slots in pairs(fields or {}) do
    for i, slot in ipairs(slots) do
      if slot.species ~= header[field].slots[i].species then out[Pokemon.keyName(slot.species)] = true end
    end
  end
  return out
end

local function guests()
  wild.setOption("wild", "region")
  local onRoute = guestsOn("FR_ROUTE5")
  lent = onRoute.BELLSPROUT and "BELLSPROUT" or "ODDISH"
  check(onRoute[lent], "Kanto's Route 5 lends the other version's " .. lent)
  check(next(guestsOn("SEVII_ONE_ISLAND")), "One Island has guests")
  check(guestsOn("EM_ROUTE114").ZANGOOSE, "Hoenn's Route 114 lends Ruby's ZANGOOSE")
  local kanto, hoenn = guestsOn("FR_VICTORY_ROAD_1F"), guestsOn("EM_VICTORY_ROAD_1F")
  check(kanto.ARBOK or kanto.SANDSLASH, "Kanto's Victory Road has Kanto's")
  check(not (hoenn.ARBOK or hoenn.SANDSLASH), "and Hoenn's does not")
end

-- The game's own Pokedex, on the AREA page of `species` in Kanto's book.
local function areaOf(species, name)
  local Dex, screen = require("src.core.game3.dex"), require("src.ui.game3.rse.pokedex")
  local session = Kit.session()
  Dex.setCaught(session.dex, species)
  screen.show(session.dex, { session = session, game = Kit.game })
  Kit.waitFor(function() return screen.active().fn == "mainInput" end)
  local state = screen.active()
  while state.selected < Pokemon.national(species) - 1 do Kit.tap("down", 12) end
  Kit.tap("a", 120)
  Kit.waitFor(function() return state.fn == "infoInput" end)
  Kit.tap("a", 60)
  Kit.waitFor(function() return state.fn == "areaInput" and state.area.inputState == 1 end)
  Kit.waitFor(function() return state.area.unknown or not state.area.glowState.markersInvisible end, 300)
  if name then Kit.shot(name) end
  local found = not state.area.unknown and state.area.page.name
  for _ = 1, 6 do if screen.active() then Kit.tap("b", 80) end end
  check(not screen.active(), "the Pokedex closes")
  return found
end

local function area()
  Kit.go("FR_ROUTE_5", 10, 10)
  local species = Pokemon.speciesFromName(lent)
  wild.setOption("wild", "game")
  equal(areaOf(species), false, "GAME: AREA has no place for " .. lent)
  wild.setOption("wild", "region")
  equal(areaOf(species, "area-" .. lent:lower()), "KANTO", "REGION: AREA has it in")
end

-- NATIONAL: nobody from the region one can sail to.
local function apart()
  wild.setOption("wild", "region")
  local wrong, count = {}, { kanto = 0, hoenn = 0 }
  local own = {}
  for id in pairs(Encounters._tables) do own[id] = guestsOn(id) end
  wild.setOption("wild", "national")
  for id in pairs(Encounters._tables) do
    local region = regions.kanto.owns(id) and "kanto" or "hoenn"
    for name in pairs(guestsOn(id)) do
      local number = Pokemon.national(Pokemon.speciesFromName(name))
      local across = region == "kanto" and number >= 252 or region == "hoenn" and number <= 151
      count[region] = count[region] + 1
      if across and not own[id][name] then wrong[#wrong + 1] = id .. " " .. name end
    end
  end
  check(count.kanto > 100 and count.hoenn > 100, ("guests: %d in Kanto, %d in Hoenn"):format(count.kanto, count.hoenn))
  check(#wrong == 0, "none lives in the other region " .. table.concat(wrong, ", "))
end

local function coverage()
  local found, missing = Coverage.closure(Coverage.sources(wild, GIVEN .. (hasJohto() and " CELEBI" or ""))), {}
  for species = 1, 411 do
    if (species < 252 or species > 276) and not found[species] then missing[#missing + 1] = Pokemon.keyName(species) end
  end
  equal(table.concat(missing, " "), "", "NATIONAL: one save gets the 386")
end

-- The engine's own encounters, on the map itself.
local function rolls()
  for map, guest in pairs({ FR_ROUTE_1 = "SENTRET", EM_ROUTE101 = "SENTRET" }) do
    Kit.go(map, 8, 8)
    local met = {}
    for _ = 1, 4000 do
      local one = Encounters.rollSweetScent(M.Map.current, "land")
      if one then met[Pokemon.keyName(one.species)] = true end
    end
    check(met[guest] and not (map == "FR_ROUTE_1" and met.POOCHYENA) and not (map == "EM_ROUTE101" and met.RATTATA),
      map .. ": " .. guest .. " comes, and nobody from across the sea")
  end
end

local function standing(map, owner)
  for _, def in ipairs(M.Objects.runtimeByMap[map] or {}) do
    if tostring(def.owner):find(owner, 1, true) then return def end
  end
end

local function win(region)
  for number = 1, 8 do region.setBadge(number) end
  Kit.setFlag(region.flag("FLAG_SYS_GAME_CLEAR"))
end

local function spots()
  local names = {}
  for _, spot in ipairs(wild.legends()) do names[spot.map] = spot end
  check(names.FR_POKEMON_MANSION_B1F and not names.FR_ROCK_TUNNEL_B1F, "Kanto has MEW and no REGIROCK")
  check(names.EM_ROUTE118 and not names.EM_VICTORY_ROAD_B2F, "Hoenn has RAIKOU and no MEWTWO")
  local waits = not hasJohto()
  check((names.EM_PETALBURG_WOODS ~= nil) == waits and (names.FR_VIRIDIAN_FOREST ~= nil) == waits,
    waits and "CELEBI is in both" or "CELEBI is left to Johto")
  return names
end

local function visit(spot)
  Kit.go(spot.map, spot.x, spot.y + 1, "up")
  check(standing(spot.map, "adv_wild:legends"), spot.name .. " stands on " .. spot.map)
  Kit.shot("legend-" .. spot.name:lower() .. "-" .. spot.map:sub(1, 2):lower())
end

local function noCelebi()
  Kit.go("EM_PETALBURG_WOODS", 42, 10, "up")
  check(not standing("EM_PETALBURG_WOODS", "adv_wild"), "nobody in PETALBURG WOODS")
  Kit.go("FR_VIRIDIAN_FOREST", 12, 31, "up")
  check(not standing("FR_VIRIDIAN_FOREST", "adv_wild"), "nor in VIRIDIAN FOREST")
end

local function legends()
  local names = spots()
  Kit.go("FR_POKEMON_MANSION_B1F", 31, 5, "up")
  check(not standing("FR_POKEMON_MANSION_B1F", "adv_wild"), "before Kanto's League MEW is not there")
  win(regions.hoenn)
  Kit.go("FR_ROUTE_1", 8, 8)
  check(not standing("FR_POKEMON_MANSION_B1F", "adv_wild"), "nor with Hoenn's won")
  check(standing("EM_ROUTE118", "adv_wild"), "but RAIKOU is in Hoenn")
  win(regions.kanto)
  for _, spot in pairs(names) do visit(spot) end
  if hasJohto() then noCelebi() end
end

local function tickets(map, wanted, name)
  local sailor = standing(map, "adv_wild:tickets")
  if not check(sailor, name .. "'s sailor is there") then return end
  Kit.go(map, sailor.x, sailor.y + 1, "up")
  Kit.shot("sailor-" .. name:lower())
  local got = {}
  for _ = 1, 5 do
    Kit.tap("a", 20)
    Kit.finish("a")
  end
  for _, item in ipairs({ MYSTIC, AURORA, EON, OLD_MAP }) do
    if M.Bag.has(Kit.session().bag, item, 1) then got[#got + 1] = item end
    M.Bag.set(Kit.session().bag, item, 0)
  end
  equal(table.concat(got, " "), wanted, name .. "'s sailor gives")
end

local function sailors()
  Kit.go("FR_VERMILION_CITY", 22, 29, "up")
  tickets("FR_VERMILION_CITY", tostring(MYSTIC), "Kanto")
  Kit.go("EM_LILYCOVE_CITY_HARBOR", 13, 12, "up")
  tickets("EM_LILYCOVE_CITY_HARBOR", AURORA .. " " .. EON, "Hoenn")
end

-- Kanto's roam one after the other, and leave Hoenn's alone.
local function beasts()
  local Roamer, Dex = require("src.core.game3.roamer"), require("src.core.game3.dex")
  local function species() local one = Kit.session().roamer return one and one.active and one.species end
  local latias = Pokemon.speciesFromName("LATIAS")
  Kit.go("EM_ROUTE101", 8, 8)
  Roamer.initRse(Kit.session(), false)
  Kit.go("FR_ROUTE_1", 8, 8)
  check(not species(), "none roams in Kanto before the story's")
  Roamer.init(Kit.session(), 1)
  for _, name in ipairs({ "RAIKOU", "ENTEI", "SUICUNE" }) do
    equal(species(), Pokemon.speciesFromName(name), name .. " roams")
    check(Kit.session().roamer.map:find("^FR_"), "in Kanto: " .. Kit.session().roamer.map)
    Dex.setCaught(Kit.session().dex, species())
    Kit.session().roamer.active = false
    Kit.go("EM_ROUTE101", 8, 8)
    equal(species(), latias, "and LATIAS in Hoenn")
    Kit.go("FR_ROUTE_1", 8, 8)
  end
  check(not species(), "the three caught: none roams")
end

return Kit.run("wild", { start, guests, area, apart, coverage, rolls, beasts, legends, sailors })
