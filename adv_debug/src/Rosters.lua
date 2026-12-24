-- Who can be fought: the game's trainers, bosses apart.
--
--   bosses     a row for each person: leaders, the Elite Four, the champion,
--              the rival, the teams' heads and the few named trainers
--   trainers   a row for each class of the rest
--
-- A row holds its battles; levels and sizes are the ones the game's own
-- table has, before any mod raises them.
--
-- Pure: a trainer is { id, const (pret's TRAINER_* name), classConst
-- (TRAINER_CLASS_*), className, name, count, top (level), double }.
local MODULE = ...
local Names = require(MODULE:gsub("Rosters$", "Names"))

local Rosters = {}

-- In the order of the page; the first that fits names the kind.
Rosters.BOSSES = {
  { kind = "Leader", class = "LEADER" },
  { kind = "Elite Four", class = "ELITE_FOUR" },
  { kind = "Champion", class = "CHAMPION" },
  { kind = "Rival", class = "RIVAL_EARLY" },
  { kind = "Rival", class = "RIVAL_LATE" },
  { kind = "Rival", trainer = "^TRAINER_MAY_" },
  { kind = "Rival", trainer = "^TRAINER_BRENDAN_" },
  { kind = "Trainer", trainer = "^TRAINER_WALLY_" },
  { kind = "Trainer", trainer = "^TRAINER_STEVEN$" },
  { kind = "Team Rocket", class = "BOSS" },
  { kind = "Aqua Leader", class = "AQUA_LEADER" },
  { kind = "Magma Leader", class = "MAGMA_LEADER" },
  { kind = "Aqua Admin", class = "AQUA_ADMIN" },
  { kind = "Magma Admin", class = "MAGMA_ADMIN" },
}

-- FireRed and LeafGreen keep 88 trainers of Ruby and Sapphire that nobody
-- meets, before their own first one.
local FIRST_KANTO = 89

local function hidden(trainer, family)
  return trainer.count == 0 or (trainer.name or "") == "" or trainer.const:find("_PLACEHOLDER$") ~= nil
    or (family == "frlg" and trainer.id < FIRST_KANTO)
end

local function bossRank(trainer)
  for rank, boss in ipairs(Rosters.BOSSES) do
    if boss.class and trainer.classConst == "TRAINER_CLASS_" .. boss.class then return rank, boss.kind end
    if boss.trainer and trainer.const:find(boss.trainer) then return rank, boss.kind end
  end
end

-- "Lv 29, 5 mons".
function Rosters.size(battle)
  return ("Lv %d, %d %s"):format(battle.top, battle.count, battle.count == 1 and "mon" or "mons")
end

local function words(text)
  local out = {}
  for word in tostring(text):upper():gsub("[^%w]+", " "):gmatch("%S+") do out[#out + 1] = word end
  return out
end

local function drop(tokens, taken)
  local out = {}
  for _, token in ipairs(tokens) do if not taken[token] then out[#out + 1] = token end end
  return out
end

-- What tells a battle from the others of its row, out of its pret name:
-- "TRAINER_MAY_ROUTE_110_MUDKIP" of May's is "Route 110 Mudkip", and
-- "TRAINER_WALLY_3", with no more to say, "Wally 3".
function Rosters.battleLabel(trainer, person)
  local taken = { TRAINER = true, OF = true }
  for _, word in ipairs(words((trainer.classConst or ""):gsub("^TRAINER_CLASS_", ""))) do taken[word] = true end
  local rest = drop(words(trainer.const), taken)
  if person then
    local own = {}
    for _, word in ipairs(words(person)) do own[word] = true end
    local place = drop(rest, own)
    if table.concat(place):find("%a") then rest = place end
  end
  return (Names.title(table.concat(rest, " ")):gsub(" And ", " & "))
end

local function newBattle(trainer, person)
  return { id = trainer.id, label = Rosters.battleLabel(trainer, person), count = trainer.count,
    top = trainer.top, double = trainer.double }
end

local function addTo(groups, key, group, battle)
  local held = groups[key]
  if not held then
    held, groups[key] = group, group
    held.battles, groups[#groups + 1] = {}, group
  end
  held.battles[#held.battles + 1] = battle
end

local function byLevel(a, b)
  if a.top ~= b.top then return a.top < b.top end
  return a.id < b.id
end

-- Sorts each row's battles by level, and the rows with `before`.
local function finish(groups, before)
  local out = {}
  for i, group in ipairs(groups) do
    table.sort(group.battles, byLevel)
    out[i] = group
  end
  table.sort(out, before)
  return out
end

local function bossBefore(a, b)
  if a.rank ~= b.rank then return a.rank < b.rank end
  return byLevel(a.battles[1], b.battles[1])
end

local function nameBefore(a, b)
  if a.label ~= b.label then return a.label < b.label end
  return byLevel(a.battles[1], b.battles[1])
end

-- opts: family, rival (the name the player gave them: the FireRed and
-- LeafGreen rival's rows all say TERRY).  Answers bosses, trainers.
function Rosters.group(trainers, opts)
  local bosses, classes = {}, {}
  for _, trainer in ipairs(trainers) do
    if not hidden(trainer, opts.family) then
      local rank, kind = bossRank(trainer)
      if rank then
        local name = trainer.name == "TERRY" and opts.rival or trainer.name
        addTo(bosses, kind .. name, { label = Names.title(name), kind = kind, rank = rank },
          newBattle(trainer, trainer.name))
      else
        addTo(classes, trainer.classConst, { label = Names.title(trainer.className) }, newBattle(trainer))
      end
    end
  end
  return finish(bosses, bossBefore), finish(classes, nameBefore)
end

return Rosters
