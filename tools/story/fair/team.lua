-- The fair team: Pokemon a player would have, at the levels their battles gave
-- them.  They are healed between battles and nothing helps them in one.
local Exp = require("tools.story.fair.exp")
local Moveset = require("tools.story.fair.moveset")
local Order = require("tools.story.fair.order")
local Roster = require("tools.story.fair.roster")
local Sturdy = require("tools.story.sturdy")
local Fair = {}
Fair.__index = Fair

-- Emerald's tests count their own team of four, and expect to be in time to
-- talk to each gym trainer; an optional one can end up out of reach.
Fair.IGNORES = { "the party is restored after the multi battle", "battle won (nil)" }

function Fair.new(S, version, mods)
  local self = setmetatable({ S = S, mods = mods or {}, roster = Roster[version], easy = false, playing = false }, Fair)
  self:keepOwn()
  return self
end

-- The engine's tests set their team's levels and moves on the way, and teach
-- an HM to a place in the party: here that is whoever the roster says.
function Fair:keepOwn()
  local S, ItemUse = self.S, require("src.core.game3.item_use")
  function S.setLevel() end
  function S.setMoves() end
  local useTm = ItemUse.useTm
  function ItemUse.useTm(session, bag, item, slot)
    local at = self:carrier(item)
    if not at then return useTm(session, bag, item, slot) end
    local mon = table.remove(session.party, at)
    table.insert(session.party, slot, mon)
    self:teach(mon)
    return true
  end
  self:teachOnReceipt()
end

-- An HM may be needed in the stop that gives it.
function Fair:teachOnReceipt()
  local S, known = self.S, nil
  local settle = S.settle
  function S.settle(...)
    local result = settle(...)
    local now = S.session() and self:machines()
    if known and now and now ~= known then
      for _, mon in ipairs(self:party()) do self:teach(mon) end
    end
    known = now or known
    return result
  end
end

-- How many of the HMs are in the bag.
function Fair:machines()
  local count = 0
  for _, item in pairs(Roster.MACHINES) do
    if self.S.hasItem(item) then count = count + 1 end
  end
  return count
end

-- Where the one who learns this machine stands in the party.
function Fair:carrier(item)
  for i, mon in ipairs(self:party()) do
    for _, name in ipairs(self:row(mon).machines or {}) do
      if self.S.item(Roster.MACHINES[name]) == item then return i end
    end
  end
end

local function Pokemon() return require("src.core.game3.pokemon") end

local function expFor(mon, level)
  return require("src.core.game3.summary_data").expForLevel(Pokemon().growthRate(mon.species), level)
end

local function move(id)
  local def = require("src.core.game3.battle.moves").get(id) or {}
  return { id = id, power = def.power, type = tonumber(def.type) or 0, accuracy = def.accuracy }
end

function Fair:party() return self.S.session().party end

-- What a Pokemon learnt by level, as it is now or before it evolved.
function Fair:known(mon, base)
  local avoid, out = {}, {}
  for _, name in ipairs(Moveset.AVOID) do avoid[self.S.move("MOVE_" .. name)] = true end
  for _, species in ipairs({ mon.species, base }) do
    for _, row in ipairs(Pokemon().learnset(species)) do
      local id = tonumber(row[2] or row.move)
      if tonumber(row[1] or row.level) <= mon.level and not avoid[id] then out[#out + 1] = move(id) end
    end
  end
  return out
end

-- Whether `species` is a roster row's, as it was caught or evolved.
function Fair:isOf(row, species)
  local line = { self.S.species("SPECIES_" .. row.species) }
  for _, one in ipairs(line) do
    if one == species then return true end
    for _, evolution in ipairs(Pokemon().evolutions(one)) do
      line[#line + 1] = tonumber(evolution.species or evolution.target or evolution[3])
    end
  end
  return false
end

function Fair:row(mon)
  for _, row in ipairs(self.roster) do
    if self:isOf(row, mon.species) then return row end
  end
  return self:isOf(self.roster.starter, mon.species) and self.roster.starter or {}
end

function Fair:teach(mon)
  local row, taught = self:row(mon), {}
  for _, name in ipairs(row.machines or {}) do
    if self.S.hasItem(Roster.MACHINES[name]) then taught[#taught + 1] = move(self.S.move("MOVE_" .. name)) end
  end
  local base = row.species and self.S.species("SPECIES_" .. row.species)
  local ids = Moveset.pick(self:known(mon, base), taught,
    { types = Pokemon().types(mon.species), atk = mon.atk, spa = mon.spa })
  if #ids == 0 then return end
  mon.moves, mon.pp, mon.maxPp = ids, {}, {}
  for i, id in ipairs(ids) do
    local pp = Pokemon().movePp(id)
    mon.pp[i], mon.maxPp[i] = pp, pp
  end
end

-- After its level moved: evolves as far as that takes it, stats, moves.
function Fair:grow(mon)
  local Evolution, session = require("src.core.game3.evolution"), self.S.session()
  for _ = 1, 2 do
    local target = Evolution.levelTarget(mon, session)
    if target then Evolution.apply(mon, target, session) end
  end
  Pokemon().applyStats(mon)
  self:teach(mon)
end

function Fair:growAll()
  for _, mon in ipairs(self:party()) do self:grow(mon) end
  self.S.healParty()
end

function Fair:lowest()
  local level = Exp.MAX
  for _, mon in ipairs(self:party()) do level = math.min(level, mon.level) end
  return level
end

-- Where a roster row stands in the party, if it is there.
function Fair:find(row)
  for i, mon in ipairs(self:party()) do
    if self:isOf(row, mon.species) then return i end
  end
end

-- The party without what the story gave on the way (Castform, Lapras).
function Fair:members()
  local out = {}
  for _, mon in ipairs(self:party()) do
    if self:row(mon).species then out[#out + 1] = mon end
  end
  return out
end

-- Before each stop: whoever can be had by now joins, and new HMs are taught.
function Fair:ready(badges)
  self.playing = true
  self.S.session().party = self:members()
  for name, from in pairs(Roster.AWAY) do
    local item = Roster.MACHINES[name]
    if badges >= from and not self.S.hasItem(item) then self.S.giveItem(item) end
  end
  for _, row in ipairs(self.roster) do
    if row.badges <= badges and not self:find(row) then
      self.S.giveMon("SPECIES_" .. row.species, self:lowest())
    end
  end
  self:growAll()
end

function Fair:frame(state, phase)
  -- They evolve once the experience is shared, by the level they keep.
  require("src.core.game3.battle")._leveledUp = {}
  if self.easy and phase == "command" then Sturdy.refresh(state) end
end

local LOST = { lose = true, whiteout = true, blackout = true, draw = true }

function Fair:after(record)
  Exp.share(self:members(), Exp.collect(record.team), expFor)
  self:growAll()
  if self.playing and LOST[record.result] then self.lost = record end
end

-- What the attacker's moves do to the defender; a foe's are taken to be of
-- its own types.
local function hit(attacker, defender)
  local effectiveness = require("src.core.game3.battle.types").effectiveness
  local against, with = Pokemon().types(defender.species), {}
  for _, id in ipairs(attacker.moves or {}) do
    local def = move(id)
    if (tonumber(def.power) or 0) > 0 then with[#with + 1] = def.type end
  end
  if not attacker.moves then with = Pokemon().types(attacker.species) end
  local best = 0
  for _, type in ipairs(with) do best = math.max(best, effectiveness(type, against[1], against[2])) end
  return best
end

-- As far as they can be trained: LEVEL CAP holds here too.
function Fair:limit()
  local exp = self.mods.adv_exp
  return exp and exp.levelCap and exp.levelCap() or Exp.MAX
end

-- Before another go at the ones who won: the best against them in front, and
-- `levels` more each, as if trained in the grass.  Answers how many it was.
function Fair:train(record, levels)
  local before, limit = self:lowest(), self:limit()
  for _, mon in ipairs(self:party()) do
    mon.level = math.max(mon.level, math.min(limit, mon.level + levels))
    mon.exp = math.max(mon.exp, expFor(mon, mon.level))
  end
  self:growAll()
  Order.sort(self:party(), record.foes, hit)
  return self:lowest() - before
end

function Fair:describe()
  local out = {}
  for i, mon in ipairs(self:members()) do out[i] = ("%s %d"):format(Pokemon().name(mon.species), mon.level) end
  return table.concat(out, ", ")
end

return Fair
