-- Driver: Party, Items, Money and Coins of the debug menu, in the real game
-- (tools/driver.sh).  Two runs, a fresh process each:
--
--   VERSION=... tools/driver.sh adv_debug/tests/drivers/party.lua
--   ADV_PHASE=2 VERSION=... tools/driver.sh adv_debug/tests/drivers/party.lua
--
-- Phase 1 adds a Pokemon to a new game with the pad and changes it row by
-- row, fills the bag, then tries every nature, ability, gender and shiny on
-- real species, and saves.  Phase 2 continues that save and reads all back.
local lib = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_debug/tests/drivers/lib.lua")
local Pokemon = require("src.core.game3.pokemon")
local Bag = require("src.core.game3.bag")

local CHARMANDER, LEVEL = 4, 45
-- One in eight female and two abilities, half and half, no gender, Unown.
local SWEEP = { 133, 25, 81, 201 }

return function(game)
  local D = lib(game)

  local function addWithPad()
    D.choose("Party")
    D.choose("Add a Pokemon")
    D.shot("species")
    D.choose("Charmander")
    D.shot("party")
    D.choose("Charmander")
  end

  local function editWithPad()
    D.choose("Level")
    D.press("right", 4)
    D.press("a")
    D.choose("Moves of its level")
    D.choose("Move 1")
    D.shot("moves")
    D.choose("Dragon Claw")
    D.choose("Held item")
    D.shot("held")
    D.choose("Leftovers")
    D.choose("Nature")
    D.shot("nature")
    D.equal(D.value("Adamant"), "+Attack -Sp. Atk", "what a nature does")
    D.choose("Adamant")
    D.choose("Shiny")
    D.choose("Gender")
    D.choose("IVs")
    D.choose("All 31")
    D.press("b")
    D.choose("EVs")
    D.choose("Attack")
    D.press("down")
    D.press("a")
    D.shot("evs")
    D.press("b")
  end

  local function checkMon(gender)
    local mon = D.session().party[1]
    D.equal(mon.species, CHARMANDER, "species")
    D.equal(mon.level, LEVEL, "level")
    D.equal(Pokemon.moveName(mon.moves[1]):upper():gsub("[^%a]", ""), "DRAGONCLAW", "first move")
    D.equal(tonumber(mon.item), 200, "holds Leftovers")
    D.equal(Pokemon.natureId(mon.personality), 3, "nature Adamant")
    D.equal(Pokemon.isShiny(mon), true, "shiny")
    if gender then D.equal(Pokemon.gender(mon.species, mon.personality), gender, "gender") end
    D.equal(mon.ivs.spe, 31, "IVs")
    D.equal(mon.evs.atk, 255, "EVs")
    local stats = Pokemon.calcStats(mon.species, mon.level, mon.ivs, mon.evs, mon.personality)
    D.equal(mon.attack, stats.attack, "the stats follow")
    return mon
  end

  local function items()
    D.choose("Items")
    D.choose("Potion")
    D.press("right", 2)
    D.press("a")
    D.shot("items")
    D.press("select", 2)
    D.choose("Every TM and HM")
    D.shot("machines")
    D.press("b")
    D.choose("Money")
    D.press("right")
    D.press("a")
    D.choose("Coins")
    D.press("right")
    D.press("a")
    D.shot("root")
  end
  local function checkBag()
    local session = D.session()
    D.equal(Bag.get(session.bag, 13), 21, "Potions")
    D.check(Bag.has(session.bag, 289) and Bag.has(session.bag, 338) and Bag.has(session.bag, 346), "every TM and HM")
    D.equal(session.money, 103000, "money")
    D.equal(session.coins, 1000, "coins")
  end

  -- Every nature, slot, gender and shiny of `species`: nothing else moves.
  local function sweep(mons, species)
    local mon = { species = species, level = 50, personality = 305419896 + species, otId = 12345, otSecretId = 777,
      moves = {}, pp = {}, maxPp = {}, ivs = {}, evs = {} }
    local wrong, tried = {}, 0
    local function try(name, value)
      local before = mons:traits(mon)
      local ok = mons:wish(mon, { [name] = value })
      local after = mons:traits(mon)
      tried, before[name] = tried + 1, value
      for trait, want in pairs(before) do
        if not ok or after[trait] ~= want then wrong[#wrong + 1] = name .. "=" .. tostring(value) .. ":" .. trait end
      end
      if Pokemon.isShiny(mon) ~= after.shiny then wrong[#wrong + 1] = "the engine's shiny" end
    end
    local gender = mons:traits(mon).gender
    for nature = 0, 24 do
      try("nature", nature)
      try("shiny", nature % 2 == 0)
      if species ~= 201 then try("slot", math.floor(nature / 2) % 2) end
      if gender ~= "U" then try("gender", nature % 3 == 0 and "F" or "M") end
    end
    D.check(#wrong == 0, ("species %d: %d changes, none moves another: %s"):format(species, tried,
      table.concat(wrong, " ", 1, math.min(6, #wrong))))
  end

  -- Every species, held item and move can be shown.
  local function lists(catalog)
    local count = 0
    for tab = 1, 3 do count = count + #catalog:speciesRows(tab) end
    D.equal(count, 386, "species to pick")
    D.check(#catalog:allMoves() >= 353, #catalog:allMoves() .. " moves to pick")
    D.check(#catalog:items() > 250, #catalog:items() .. " items")
  end

  D.run(function()
    local exports = D.boot(os.getenv("ADV_PHASE") == "2")
    if os.getenv("ADV_PHASE") == "2" then
      checkMon()
      checkBag()
      return
    end
    if not D.openMenu() then return end
    addWithPad()
    local before = Pokemon.gender(CHARMANDER, D.session().party[1].personality)
    editWithPad()
    D.shot("mon")
    local mon = checkMon(before == "M" and "F" or "M")
    D.press("b", 2)
    items()
    checkBag()
    for _, species in ipairs(SWEEP) do sweep(exports.party.mons, species) end
    lists(exports.party.catalog)
    for id = 1, 440 do
      if Pokemon.national(id) and Pokemon.stats(id) then exports.party.mons:setSpecies(mon, id) end
    end
    exports.party.mons:setSpecies(mon, CHARMANDER)
    exports.party.mons:setMove(mon, 1, 337)
    D.press("b", 2)
    D.check(game:saveGame() ~= false, "game saved")
  end)
end
