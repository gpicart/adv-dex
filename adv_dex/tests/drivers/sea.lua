-- Driver: the Advance Dex pack with Kanto and Hoenn in one game.  From a
-- checkout of gpicart/adv-across-the-sea beside this one:
--
--   EMERALD_ROM=<path> FIRERED_ROM=<path> tools/driver.sh ../adv-dex/adv_dex/tests/drivers/sea.lua \
--     ../adv-dex/adv_{wild,dexnav,pokedex,evos,shiny}
--
-- In each region: the DexNav's name and Pokemon, its rocks, the stores'
-- stones, the Pokedex's models and where it says a guest lives, and a shiny
-- one.  Advance Wild has its own (adv_wild/tests/drivers/sea.lua).
local Kit = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_across_the_sea/tests/drivers/kit.lua")
local M, check, equal = Kit.M, Kit.check, Kit.equal

local NOTEBOOK = 900
local mods, regions, Pokemon

-- START as the game has it: the POKéPAD's tiles are the Sea's to check.
local function classicMenu()
  local class, menu = require("mods.adv_across_the_sea.src.RegionOptions"), require("src.ui.game3.start_menu")
  local pair, options = class.pair, nil
  function class.pair(self, row)
    options = self
    return pair(self, row)
  end
  menu.show({ session = Kit.session(), game = Kit.game })
  menu.close(true)
  class.pair = pair
  for _, row in ipairs(options.ROWS) do
    while row.key == "menu" and options:get("menu") ~= "classic" do options:step(row, 1) end
  end
end

local function start()
  Pokemon = require("src.core.game3.pokemon")
  mods, regions = Kit.game.mods.exports, {}
  for _, region in ipairs(mods.adv_across_the_sea.regions()) do regions[region.id] = region end
  M.Party.giveMon(Kit.session(), Pokemon.speciesFromName("GEODUDE"), 60)
  for _, name in ipairs({ "POKEDEX", "POKEMON" }) do
    Kit.setFlag(regions.hoenn.flag("FLAG_SYS_" .. name .. "_GET"))
  end
  classicMenu()
end

-- START, down to the DexNav's row, A.
local function openNav()
  local StartMenu = require("src.ui.game3.start_menu")
  Kit.tap("start")
  Kit.waitFor(function() return M.Stack.top() end, 200)
  for _ = 1, #StartMenu.ENTRIES do
    if StartMenu.ENTRIES[StartMenu.cursor].id == "dexnav" then break end
    Kit.tap("down", 4)
  end
  Kit.tap("a", 20)
  local top = M.Stack.top()
  return check(top and top.id == "adv_dexnav", "the DexNav opens") and top.mod.view
end
local function leave() Kit.press("b", function() return M.Stack.top() == nil end) end

local function guests(view)
  local out = {}
  for _, way in ipairs(view.ways) do
    for _, row in ipairs(way.rows) do
      if row.guest then out[#out + 1] = Pokemon.keyName(row.species) end
    end
  end
  return table.concat(out, " ")
end

local function dexnav()
  for _, case in ipairs({
    { "FR_ROUTE_5", "ROUTE 5", "BELLSPROUT" }, { "FR_VICTORY_ROAD_1F", "VICTORY ROAD", "SANDSLASH" },
    { "EM_ROUTE114", "ROUTE 114", "ZANGOOSE" }, { "FR_PALLET_TOWN", "PALLET TOWN", "" },
  }) do
    Kit.go(case[1], 10, 10)
    local view = openNav()
    if view then
      equal(view.title, case[2], case[1])
      check(guests(view):find(case[3], 1, true), "its guests: " .. guests(view))
      Kit.shot("dexnav-" .. case[1]:lower())
    end
    leave()
  end
end

-- The first one with that picture on a map.
local function rockOn(map, picture)
  for _, def in ipairs(Kit.game.data.maps[map].objects or {}) do
    if def.graphicsId == picture then return def end
  end
end

local function rocks()
  Kit.go("EM_ROUTE101", 10, 10, "up")  -- the engine's picture of a rock is the region's, read in Hoenn
  local Field = require("mods.adv_dexnav.src.Field")
  local Call = require("mods.adv_dexnav.src.Call")
  local parts = {}
  for name, path in pairs({ Bag = "core.game3.bag", FieldMoves = "core.game3.field_moves",
    ItemUse = "core.game3.item_use", Map = "core.game3.map", Objects = "core.game3.objects",
    Player = "core.game3.player", Runtime = "core.game3.runtime", Space = "core.game3.scripting.space" }) do
    parts[name] = require("src." .. path)
  end
  local Engine = require("mods.adv_dexnav.src.shared.Engine")
  parts.regions = require("mods.adv_dexnav.src.shared.Regions").forMod(
    { find = function(id) return { exports = mods[id] } end }, Engine)
  local cases = { { "FR_ROCK_TUNNEL_B1F", regions.kanto.sprite("OBJ_EVENT_GFX_ROCK_SMASH_ROCK") },
    { "EM_ROUTE111", parts.FieldMoves.GFX_IDS.ROCK_SMASH_ROCK } }
  for _, case in ipairs(cases) do
    local rock = rockOn(case[1], case[2])
    if check(rock, case[1] .. " has a rock") then
      Kit.go(case[1], rock.x, rock.y + 1, "up")
      check(Field.around(parts, Call.RODS).rock, "and the DexNav sees it")
    end
  end
end

local VITAMINS = { 63, 64, 65, 66, 67, 70 }
-- The department stores' clerks sell nothing else.
local function vitamins(items)
  local sold = {}
  if #items ~= #VITAMINS then return false end
  for _, id in ipairs(items) do sold[id] = true end
  for _, id in ipairs(VITAMINS) do if not sold[id] then return false end end
  return true
end

local function stores()
  local Marts = require("src.core.game3.marts")
  Marts.ensure()
  local keys = {}
  for key, entry in pairs(Marts._byKey) do if vitamins(entry.items) then keys[#keys + 1] = key end end
  Kit.go("FR_CELADON_CITY", 11, 16)
  for _, key in ipairs(keys) do equal(#Marts.itemsFor(key), 14, "Celadon's " .. tostring(key) .. " sells") end
  Kit.go("EM_LILYCOVE_CITY", 24, 15)
  local stoneClerk = mods.adv_across_the_sea.hasStoneClerk
  local count = stoneClerk and stoneClerk("hoenn") and 12 or 18  -- the six stones, when another clerk has them
  for _, key in ipairs(keys) do equal(#Marts.itemsFor(key), count, "Lilycove's " .. tostring(key) .. " sells") end
end

-- The script of the badge, as its leader runs it.
local function badgeScript(region, number)
  local flag = region.flag(("FLAG_BADGE%02d_GET"):format(number))
  for key, rows in pairs(M.Space.bundle.scripts) do
    for _, row in ipairs(rows) do
      if row.op == "setflag" and row.flag == flag then return key end
    end
  end
end

local function has() return M.Bag.has(Kit.session().bag, NOTEBOOK, 1) end

-- Two badges of Hoenn's and Kanto's second make the fourth.
local function models()
  regions.hoenn.setBadge(1)
  regions.hoenn.setBadge(2)
  regions.kanto.setBadge(1)
  Kit.go("FR_CERULEAN_CITY_GYM", 8, 14)
  check(not has(), "three badges, no notebook")
  M.Space.startScript(badgeScript(regions.kanto, 2))
  Kit.press("a", function() return has() end)
  Kit.U.wait(40)
  Kit.shot("models-leader")
  Kit.finish("a")
  check(has() and Kit.wasSaid("4 BADGES"), "Misty's badge is the fourth: the NOTEBOOK")
end

local function pokedex()
  local dex = Kit.session().dex
  local Dex = require("src.core.game3.dex")
  for _, name in ipairs({ "BELLSPROUT", "ZANGOOSE" }) do
    Dex.setSeen(dex, Pokemon.speciesFromName(name))
    Dex.setCaught(dex, Pokemon.speciesFromName(name))
  end
  local function whereIs(name)
    local out = {}
    for _, row in ipairs(mods.adv_pokedex.where(Pokemon.speciesFromName(name))) do
      out[#out + 1] = tostring(row.place or row.name)
    end
    return table.concat(out, ", ")
  end
  check(whereIs("BELLSPROUT"):find("ROUTE 5", 1, true), "BELLSPROUT: " .. whereIs("BELLSPROUT"))
  check(whereIs("ZANGOOSE"):find("ROUTE 114", 1, true), "ZANGOOSE: " .. whereIs("ZANGOOSE"))
end

local function shiny()
  local maps = { "FR_ROUTE_1", "EM_ROUTE101" }
  for _, map in ipairs(maps) do
    Kit.go(map, 8, 8)
    mods.adv_shiny.tests.shiny.shiny = true
    local session, foe = Kit.session(), { species = 19, level = 5, personality = 12345 }
    local begin = M.Bridge.start
    M.Bridge.start = function() return true end
    M.Bridge.startWild(M.Runtime._mod, Kit.game, foe, {})
    M.Bridge.start = begin
    foe.otId, foe.otSecretId = session.trainerId, Pokemon.playerSecretId(session)
    check(Pokemon.isShiny(foe), map .. ": a shiny one")
  end
end

return Kit.run("dex", { start, dexnav, rocks, stores, models, pokedex, shiny })
