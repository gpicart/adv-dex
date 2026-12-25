-- The options mods declare with `mod.options`, in the shape
-- src/ModPage.lua reads (Settings.ROWS, options(), setOption).  They are the
-- ones of the game's MODS screen: they belong to the game, not to a save.
local ModOptions = {}

local TOGGLE = { { true, "ON" }, { false, "OFF" } }

-- The engine's choices are { label, value }; a toggle has none.
local function valuesOf(row)
  if row.type == "toggle" then return TOGGLE end
  local values = {}
  for i, choice in ipairs(row.choices or {}) do values[i] = { choice[2], choice[1] } end
  return values
end

-- `parts`: the engine's Runtime and ManagerState.  `ids`: the mods, whose
-- options go one after the other; one that is not there has none.
-- `atStart`: the keys they read only when the game starts, { [key] = true }.
function ModOptions.new(parts, ids, atStart)
  local schemas = parts.Runtime._game.mods.optionSchemas
  local rows, declared, owner = {}, {}, {}
  for _, id in ipairs(ids) do
    for _, row in ipairs(schemas[id] or {}) do
      rows[#rows + 1] = { key = row.key, label = row.label, values = valuesOf(row) }
      declared[row.key], owner[row.key] = row, id
    end
  end
  -- The engine's own reader and writer, which only ask for the game.
  local manager = setmetatable({ game = parts.Runtime._game }, { __index = parts.ManagerState })
  local self = { Settings = { ROWS = rows } }
  function self.options()
    local now = {}
    for key, row in pairs(declared) do now[key] = manager:optionValue(owner[key], row) end
    return now
  end
  function self.setOption(key, value) return manager:setOption(owner[key], key, value) end
  function self.note(key) return atStart[key] and "It counts from the next start of the game" or nil end
  return self
end

return ModOptions
