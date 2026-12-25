-- The options a mod declares with `mod.options`, in the shape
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

-- `parts`: the engine's Runtime and ManagerState.  `atStart`: the keys the
-- mod reads only when the game starts, { [key] = true }.
function ModOptions.new(parts, id, atStart)
  local function loader() return parts.Runtime._game.mods end
  local schema, rows = loader().optionSchemas[id] or {}, {}
  for i, row in ipairs(schema) do rows[i] = { key = row.key, label = row.label, values = valuesOf(row) } end
  -- The engine's own reader and writer, which only ask for the game.
  local manager = setmetatable({ game = parts.Runtime._game }, { __index = parts.ManagerState })
  local self = { Settings = { ROWS = rows } }
  function self.options()
    local now = {}
    for _, row in ipairs(schema) do now[row.key] = manager:optionValue(id, row) end
    return now
  end
  function self.setOption(key, value) return manager:setOption(id, key, value) end
  function self.note(key) return atStart[key] and "It counts from the next start of the game" or nil end
  return self
end

return ModOptions
