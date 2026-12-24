-- Pieces of the engine's event scripts, for the people of the mod who talk
-- and give things.  Pure Lua: every function makes rows, nothing runs them.
local ScriptRows = {}

-- What the giving script reads: item, amount, and whether it fitted.
local VAR_ITEM, VAR_AMOUNT, VAR_RESULT = 0x8000, 0x8001, 0x800D
local EQUAL, GIVE_ITEM, SAY = 1, 0, 4

function ScriptRows.append(rows, more)
  for _, row in ipairs(more) do rows[#rows + 1] = row end
  return rows
end

function ScriptRows.jump(target) return { { op = "goto", target, target = target } } end

-- The text kept under `key`, in a message box.
function ScriptRows.say(key)
  return { { op = "loadword", 0, key, dest = 0, value = key }, { op = "callstd", SAY, std = SAY } }
end

function ScriptRows.finish() return { { op = "release" }, { op = "end" } } end

local function ifResult(value, target)
  return {
    { op = "compare_var_to_value", VAR_RESULT, value, var = VAR_RESULT, value = value },
    { op = "goto_if", EQUAL, target, cond = EQUAL, target = target },
  }
end

function ScriptRows.ifFlag(flag, target)
  return { { op = "checkflag", flag, flag = flag }, { op = "goto_if", EQUAL, target, cond = EQUAL, target = target } }
end

function ScriptRows.ifHas(item, target)
  return ScriptRows.append({ { op = "checkitem", item, 1, item = item, quantity = 1 } }, ifResult(1, target))
end

-- One of `item`, on to `full` when the bag has no room.
function ScriptRows.give(item, full)
  local rows = {
    { op = "setvar", VAR_ITEM, item }, { op = "setvar", VAR_AMOUNT, 1 },
    { op = "callstd", GIVE_ITEM, std = GIVE_ITEM },
  }
  return ScriptRows.append(rows, ifResult(0, full))
end

return ScriptRows
