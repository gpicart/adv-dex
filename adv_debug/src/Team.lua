-- A trainer's team as the battle would build it now, with what the other
-- mods make of it: read, and copied to the player's party.
local MODULE = ...
local Names = require(MODULE:gsub("Team$", "Names"))

local Team = {}

Team.STATS = { "hp", "atk", "def", "spa", "spd", "spe" }

-- The rows of trainer `id`'s team, in the engine's numbers.
function Team.build(parts, id)
  local foe = assert(parts.Trainers.foeFromId(id), "no such trainer")
  if not parts.ModRuntime.wantsHook("trainer.party") then return foe.party end
  local out = parts.ModRuntime.call("trainer.party", function(_, _, party) return party end,
    foe.trainerClass, id, parts.Gen3Compat.partyNames(foe.party))
  if type(out) ~= "table" or #out == 0 then return foe.party end
  return parts.Gen3Compat.partyNums(out)
end

function Team.moves(parts, mon)
  if mon.moves and #mon.moves > 0 then return mon.moves end
  return (parts.Pokemon.movesAtLevel(mon.species, mon.level))
end

local function spread(stats)
  local out = {}
  for i, key in ipairs(Team.STATS) do out[i] = tostring(stats and stats[key] or 0) end
  return table.concat(out, " ")
end

-- What a page says of one Pokemon.  Emerald draws the personality of most
-- trainers' Pokemon in the battle: with none there is no nature to tell,
-- nor which of two abilities.
function Team.describe(parts, mon)
  local Pokemon, held = parts.Pokemon, tonumber(mon.heldItem) or 0
  local info = { name = Names.title(Pokemon.name(mon.species)), level = mon.level, moves = {},
    ivs = spread(mon.ivs), evs = spread(mon.evs),
    item = held > 0 and Names.title(parts.ItemsData.displayName(held)) or nil }
  for i, move in ipairs(Team.moves(parts, mon)) do info.moves[i] = Names.title(Pokemon.moveName(move)) end
  local ability = mon.ability or mon.abilityId
  if not ability and mon.personality then ability = Pokemon.abilityId(mon.species, mon.personality) end
  if not ability then
    local pair = Pokemon.abilities(mon.species)
    if (pair[2] or 0) == 0 or pair[2] == pair[1] then ability = pair[1] end
  end
  info.ability = ability and Names.title(Pokemon.abilityName(ability))
  if mon.personality then info.nature = Names.title(parts.SummaryData.NATURES[mon.personality % 25]) end
  return info
end

-- One of the team as a Pokemon of the player's: made by the engine as a
-- gift is, with the trainer's numbers.
local function asPlayers(parts, session, mon)
  local desk = setmetatable({ party = {}, dex = {} }, { __index = session })
  local ok, _, made = parts.Party.giveMon(desk, mon.species, mon.level, nil,
    { fixedPersonality = mon.personality, heldItem = mon.heldItem })
  assert(ok, "the engine did not make it")
  for _, key in ipairs({ "ivs", "evs" }) do
    for stat in pairs(made[key]) do made[key][stat] = mon[key] and mon[key][stat] or 0 end
  end
  made.moves, made.pp, made.maxPp = {}, {}, {}
  for i, move in ipairs(Team.moves(parts, mon)) do
    local pp = parts.Pokemon.movePp(move)
    made.moves[i], made.pp[i], made.maxPp[i] = move, pp, pp
  end
  made.hp = nil
  return parts.Pokemon.applyStats(made)
end

-- The player's party becomes `team`.
function Team.copy(parts, session, team)
  local made = {}
  for i = 1, math.min(6, #team) do made[i] = asPlayers(parts, session, team[i]) end
  assert(#made > 0, "an empty team")
  for i = #session.party, 1, -1 do session.party[i] = nil end
  for i, mon in ipairs(made) do session.party[i] = mon end
  for slot in pairs(session.move_overlay or {}) do session.move_overlay[slot] = nil end
end

return Team
