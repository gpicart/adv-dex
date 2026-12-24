-- The game as it was before a test battle, and back.
--
-- What a battle changes was read off the five games by comparing the
-- session before and after one.  The played time, the random numbers and
-- FireRed and LeafGreen's quest log go on as they are.
local Snapshot = {}

Snapshot.KEYS = { "party", "bag", "money", "coins", "dex", "flags", "vars", "gameStats", "battleOutcome",
  "move_overlay", "trainerRematches", "trainerRematchStepCounter" }
-- The running scripts' own flags and variables (Space.getStore()).
Snapshot.STORE_KEYS = { "flags", "vars" }

local function copy(value)
  if type(value) ~= "table" then return value end
  local out = {}
  for k, v in pairs(value) do out[k] = copy(v) end
  return out
end
Snapshot.copy = copy

-- `was` into `now`: the same tables, so whoever holds one sees it go back.
local function putBack(now, was)
  for k in pairs(now) do if was[k] == nil then now[k] = nil end end
  for k, v in pairs(was) do
    if type(v) == "table" and type(now[k]) == "table" then putBack(now[k], v) else now[k] = copy(v) end
  end
end

local function take(from, keys)
  local out = {}
  for _, key in ipairs(keys) do out[key] = copy(from[key]) end
  return out
end

local function give(to, keys, was)
  for _, key in ipairs(keys) do
    if type(to[key]) == "table" and type(was[key]) == "table" then
      putBack(to[key], was[key])
    else
      to[key] = copy(was[key])
    end
  end
end

function Snapshot.take(session, store)
  return { session = take(session, Snapshot.KEYS), store = take(store, Snapshot.STORE_KEYS) }
end

-- `caught`: a Pokemon caught in the battle stays, in the party or the PC,
-- and so does its page in the Pokedex.
function Snapshot.restore(snap, session, store, caught)
  local joined, dex = {}, session.dex
  for i = #snap.session.party + 1, #session.party do joined[#joined + 1] = session.party[i] end
  local kept = caught and copy(dex)
  give(session, Snapshot.KEYS, snap.session)
  give(store, Snapshot.STORE_KEYS, snap.store)
  if not caught then return end
  if kept then putBack(session.dex, kept) end
  for _, mon in ipairs(joined) do session.party[#session.party + 1] = mon end
end

return Snapshot
