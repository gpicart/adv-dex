-- The changes the party page makes to a Pokemon.  Each leaves the record as
-- the game would have made it: the stats, the experience and what comes from
-- the personality value follow.  One that cannot be answers false and why.
--
-- `Mon.new(parts)`: the engine's Pokemon, Party and SummaryData.
local MODULE = ...
local Personality = require(MODULE:gsub("Mon$", "Personality"))

local Mon = {}
Mon.__index = Mon

Mon.STATS = { { "hp", "HP" }, { "atk", "Attack" }, { "def", "Defense" }, { "spa", "Sp. Atk" }, { "spd", "Sp. Def" },
  { "spe", "Speed" } }
Mon.MAX_IV, Mon.MAX_EV, Mon.MAX_EVS = 31, 255, 510
Mon.PARTY, Mon.MOVES = 6, 4
Mon.NEW_LEVEL = 5

function Mon.new(parts) return setmetatable({ parts = parts }, Mon) end

function Mon:traits(mon) return Personality.traits(self.parts.Pokemon, mon) end

-- Stats again, and the Pokemon healed.
local function recompute(self, mon)
  mon.hp, mon.status, mon.sleep = nil, nil, nil
  self.parts.Pokemon.applyStats(mon)
  return true
end

-- What the engine writes down of the personality value.
local function readPersonality(self, mon)
  local Pokemon = self.parts.Pokemon
  mon.nature = Pokemon.natureId(mon.personality)
  mon.gender = Pokemon.gender(mon.species, mon.personality)
  mon.ability = Pokemon.abilityId(mon.species, mon.personality)
  mon.abilityId, mon.abilityNum = mon.ability, nil
end

-- `wish`: any of nature (0-24), gender ("M", "F"), slot (0, 1), shiny.
function Mon:wish(mon, wish)
  local personality = Personality.find(self.parts.Pokemon, mon, wish)
  if not personality then return false, "no such Pokemon" end
  mon.personality, mon.isShiny = personality, nil
  readPersonality(self, mon)
  return recompute(self, mon)
end

function Mon:setLevel(mon, level)
  mon.level = level
  mon.exp = self.parts.SummaryData.expForLevel(mon.growthRate or 0, level)
  return recompute(self, mon)
end

function Mon:levelMoves(mon)
  mon.moves, mon.pp, mon.maxPp = self.parts.Pokemon.movesAtLevel(mon.species, mon.level)
  return true
end

-- The nature, IVs, EVs, item, level and shininess stay; the moves are the
-- new species' at that level.
function Mon:setSpecies(mon, species)
  local Pokemon = self.parts.Pokemon
  if mon.nickname == Pokemon.name(mon.species) then mon.nickname = "" end
  mon.species, mon.speciesId, mon.name = species, species, Pokemon.name(species)
  Pokemon.tagNumbering(mon, Pokemon.NUMBERING_INTERNAL)
  mon.growthRate = (Pokemon.speciesMeta(species) or {}).growthRate or 0
  readPersonality(self, mon)
  self:setLevel(mon, mon.level)
  return self:levelMoves(mon)
end

local function removeMove(mon, slot)
  if #mon.moves <= 1 then return false, "a Pokemon needs one move" end
  for _, list in ipairs({ mon.moves, mon.pp, mon.maxPp }) do table.remove(list, slot) end
  return true
end

-- Move `id` in `slot`, nil to empty it (the ones under it move up).
function Mon:setMove(mon, slot, id)
  local Pokemon = self.parts.Pokemon
  if id == nil then return removeMove(mon, slot) end
  if Pokemon.knowsMove(mon, id) then return false, "it knows that move" end
  slot = math.min(slot, #mon.moves + 1)
  local pp = Pokemon.movePp(id)
  mon.moves[slot], mon.pp[slot], mon.maxPp[slot] = id, pp, pp
  return true
end

function Mon.setItem(mon, id)
  mon.item, mon.heldItem = id or 0, id or 0
  return true
end

function Mon:setIv(mon, key, value)
  mon.ivs = mon.ivs or {}
  mon.ivs[key] = value
  return recompute(self, mon)
end

function Mon:setEv(mon, key, value)
  self.parts.Pokemon.evsOf(mon)[key] = value
  return recompute(self, mon)
end

-- The most EVs `key` can take with what the other five have.
function Mon:evRoom(mon, key)
  local evs, others = self.parts.Pokemon.evsOf(mon), 0
  for _, stat in ipairs(Mon.STATS) do
    if stat[1] ~= key then others = others + evs[stat[1]] end
  end
  return math.max(0, math.min(Mon.MAX_EV, Mon.MAX_EVS - others))
end

function Mon:setAll(mon, field, value)
  mon[field] = mon[field] or {}
  for _, stat in ipairs(Mon.STATS) do mon[field][stat[1]] = value end
  return recompute(self, mon)
end

function Mon:setFriendship(mon, value)
  self.parts.Pokemon.setFriendship(mon, value)
  return true
end

-- ------------------------------------------------------------ the party

function Mon:add(session, species)
  if #(session.party or {}) >= Mon.PARTY then return false, "the party is full" end
  return (self.parts.Party.giveMon(session, species, Mon.NEW_LEVEL))
end

local function indexOf(party, mon)
  for i, other in ipairs(party) do if other == mon then return i end end
end

function Mon.first(party, mon)
  table.insert(party, 1, table.remove(party, indexOf(party, mon)))
  return true
end

function Mon.remove(party, mon)
  if #party <= 1 then return false, "the last Pokemon stays" end
  table.remove(party, indexOf(party, mon))
  return true
end

return Mon
