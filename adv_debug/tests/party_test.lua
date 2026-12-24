-- A Pokemon's changes (src/Mon.lua, src/Personality.lua) over a small copy
-- of the engine's own rules.
local Kit = dofile("adv_debug/tests/kit.lua")
local t = Kit.new()
local Personality, Mon = Kit.module("Personality"), Kit.module("Mon")

-- Species 1: 1 in 8 female, two abilities.  2: no gender, one ability.
-- 201: Unown.
local Pokemon = { NUMBERING_INTERNAL = 1 }
function Pokemon.natureId(p) return p % 25 end
function Pokemon.gender(species, p) return species ~= 1 and "U" or (p % 256 < 31 and "F" or "M") end
function Pokemon.abilityId(species, p) return species == 1 and p % 2 == 1 and 34 or 65 end
function Pokemon.picSpecies(species, p)
  if species ~= 201 then return species end
  local function bits(at) return math.floor(p / 2 ^ at) % 4 end
  return 413 + (bits(24) * 64 + bits(16) * 16 + bits(8) * 4 + bits(0)) % 28
end
function Pokemon.name(species) return "SPECIES" .. species end
function Pokemon.speciesMeta() return { growthRate = 3 } end
function Pokemon.tagNumbering(mon, kind) mon.speciesNumbering = kind end
function Pokemon.movePp() return 10 end
function Pokemon.knowsMove(mon, id)
  for _, move in ipairs(mon.moves) do if move == id then return true end end
  return false
end
function Pokemon.movesAtLevel(species) return { species, 33 }, { 10, 10 }, { 10, 10 } end
function Pokemon.evsOf(mon) return mon.evs end
function Pokemon.applyStats(mon) mon.maxHp = mon.level * 2; mon.hp = mon.hp or mon.maxHp end
local mons = Mon.new({ Pokemon = Pokemon, SummaryData = { expForLevel = function(_, level) return level ^ 3 end } })

local function new(species, personality)
  return { species = species, personality = personality, otId = 12345, otSecretId = 54321, level = 5, moves = { 1, 2 },
    pp = { 5, 5 }, maxPp = { 5, 5 }, nickname = "", evs = { hp = 0, atk = 0, def = 0, spe = 0, spa = 0, spd = 0 },
    ivs = {}, hp = 1 }
end
local function same(a, b, but)
  for name, value in pairs(a) do if name ~= but and b[name] ~= value then return false, name end end
  return true
end

-- Every wish, over many Pokemon: it is granted and nothing else changes.
local wrong = 0
for seed = 1, 40 do
  for _, species in ipairs({ 1, 2, 201 }) do
    local base = (seed * 1664525 + 1013904223) * 7 % 2 ^ 32
    local wishes = { { "nature", seed % 25 }, { "shiny", true }, { "shiny", false } }
    if species == 1 then
      wishes[4], wishes[5], wishes[6] = { "gender", "F" }, { "gender", "M" }, { "slot", seed % 2 }
    end
    for _, wish in ipairs(wishes) do
      local mon = new(species, base)
      local before = mons:traits(mon)
      local ok = mons:wish(mon, { [wish[1]] = wish[2] })
      local after = mons:traits(mon)
      if not (ok and after[wish[1]] == wish[2] and same(before, after, wish[1])) then wrong = wrong + 1 end
      if mon.personality < 0 or mon.personality >= 2 ^ 32 then wrong = wrong + 1 end
    end
  end
end
t.equal(wrong, 0, "each wish changes its own trait and no other")
t.equal(Personality.find(Pokemon, new(2, 7), { gender = "F" }), nil, "a gender the species has not is refused")
local shiny = new(1, 99)
mons:wish(shiny, { shiny = true, nature = 3 })
t.equal(shiny.nature, 3, "the record says its new nature")
t.equal(shiny.ability, Pokemon.abilityId(1, shiny.personality), "and its ability")
t.equal(shiny.hp, shiny.maxHp, "and it is healed")

local mon = new(1, 99)
mons:setLevel(mon, 50)
t.equal(mon.exp, 125000, "the experience follows the level")
t.equal(mon.moves[1], 1, "the moves do not")
mon.item, mon.nickname = 7, "SPECIES1"
mons:setSpecies(mon, 2)
t.equal(mon.name .. mon.nickname, "SPECIES2", "a new species, with its name")
t.equal(mon.moves[1], 2, "and its moves")
t.equal(mon.item, 7, "the item stays")
t.equal(select(2, mons:setMove(mon, 1, 33)), "it knows that move", "a move is not known twice")
mons:setMove(mon, 4, 50)
t.equal(mon.moves[3], 50, "no gap is left between the moves")
mons:setMove(mon, 1, nil)
t.equal(mon.moves[1] .. "," .. #mon.pp, "33,2", "removing one moves the others up")
mons:setMove(mon, 1, nil)
t.equal(mons:setMove(mon, 1, nil), false, "the last move stays")
mons:setEv(mon, "hp", 255)
mons:setEv(mon, "atk", 252)
t.equal(mons:evRoom(mon, "def"), 3, "510 EVs in all")
t.equal(mons:evRoom(mon, "hp"), 255, "255 in one")

local party = { 1, 2, 3 }
Mon.first(party, 3)
t.equal(table.concat(party), "312", "to the front")
Mon.remove(party, 1)
t.equal(table.concat(party), "32", "out of the party")
t.equal(Mon.remove({ 1 }, 1), false, "never the last one")
t.equal(mons:add({ party = { 1, 2, 3, 4, 5, 6 } }, 1), false, "never a seventh")
t.finish()
