-- What the trainers' AI chose each turn of the last battle, with the score
-- it gave each move and what Advance Challenge changed in them.
--
-- The engine asks its AI (Ai.chooseAction) once a turn for each of the
-- foe's Pokemon and answers the scores with the choice.  The rules that
-- spoke are read off Advance Challenge's own counters, before and after.
local AiLog = {}
AiLog.__index = AiLog

-- The counters by the export that answers them, and what each says.
AiLog.RULES = {
  { export = "switchStats", says = { threat = "Fled a knock-out", notouch = "Left: it barely hurt",
    stuck = "Left: no move hurt" } },
  { export = "healStats", says = { finish = "Kept its item to finish", wasted = "Kept an item that would not save" } },
  { export = "finishStats", says = { first = "The knock-out goes first", punches = "Focus Punch is risky now",
    charges = "A charging move is worse" } },
  { export = "spentStats", says = { spent = "A move would do nothing", stalls = "Protecting brings nothing" } },
  { export = "screenStats", says = { zeroed = "A screen would not help" } },
  { export = "weatherStats", says = { first = "Its weather goes first" } },
  { export = "newMovesStats", says = { setup = "A set-up move is worth it", lowered = "A new move is worse" } },
}

-- parts: the engine's BattleAi.  challenge(): Advance Challenge's exports,
-- nil without it.
function AiLog.new(parts, challenge)
  return setmetatable({ parts = parts, challenge = challenge, turns = {} }, AiLog)
end

function AiLog:counters()
  local out, exports = {}, self.challenge()
  for _, rule in ipairs(exports and AiLog.RULES or {}) do
    local stats = exports[rule.export] and exports[rule.export]() or {}
    for key, text in pairs(rule.says) do out[text] = stats[key] or 0 end
  end
  return out
end

-- The rules that spoke since `before`, in the order of the list.
function AiLog:spoken(before)
  local now, out = self:counters(), {}
  for _, rule in ipairs(AiLog.RULES) do
    local keys = {}
    for key in pairs(rule.says) do keys[#keys + 1] = key end
    table.sort(keys)
    for _, key in ipairs(keys) do
      local text = rule.says[key]
      if (now[text] or 0) > (before[text] or 0) then out[#out + 1] = text end
    end
  end
  return out
end

local function side(battler)
  local mon = battler and battler.mon
  if not mon then return nil end
  return { species = mon.species, percent = math.ceil(100 * (tonumber(mon.hp) or 0) / math.max(1, mon.maxHp or 1)) }
end

local function copy(list)
  local out = {}
  for i = 1, 4 do out[i] = list[i] end
  return out
end

-- One choice.  A double battle scores each target apart and does not
-- answer those scores.
function AiLog:note(st, id, act, rules)
  local own = st.double and st.battlers and st.battlers[id] or st.enemy
  self.turns[#self.turns + 1] = {
    turn = tonumber(st.turn) or 1, kind = act.kind, slot = act.slot, item = act.item, rules = rules,
    double = st.double and true or false, own = side(own), foe = not st.double and side(st.player) or nil,
    moves = copy(own and own.mon and own.mon.moves or {}), scores = not st.double and act.scores and copy(act.scores),
    next = act.kind == "switch" and st.foeParty and st.foeParty[act.slot] or nil,
  }
end

function AiLog:install()
  local Ai, log = self.parts.BattleAi, self
  local choose, start = Ai.chooseAction, Ai.battleStart
  Ai.battleStart = function(st, ...)
    if st and not st.wild then log.turns = {} end
    return start(st, ...)
  end
  Ai.chooseAction = function(st, id, ...)
    local before = log:counters()
    local act = choose(st, id, ...)
    if act and st and not st.wild then log:note(st, id or 1, act, log:spoken(before)) end
    return act
  end
end

return AiLog
