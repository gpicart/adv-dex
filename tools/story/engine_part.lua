-- Reads one of the engine's story tests and hands back its stops, without
-- running its own loop (which starts from flags set by hand).
local EnginePart = {}

local function rowName(row)
  if type(row) == "table" then return row.action or row.label or row.id or "?" end
  return row
end

-- The rows as names.  The tests look a row up by its name ("FLY"), but a row
-- is a table once a mod adds its own to the party menu.
function EnginePart.names(rows)
  local out = {}
  for i, row in ipairs(rows) do out[i] = rowName(row) end
  return out
end

-- The globals the test sees: ours, but the party menu's rows read as names.
-- `menuRows()` answers the menu's rows as they are now.
function EnginePart.globals(menuRows)
  local function named(list)
    return list ~= nil and list == menuRows() and EnginePart.names(list) or list
  end
  local tables = setmetatable({
    concat = function(list, ...) return table.concat(named(list), ...) end,
  }, { __index = table })
  return setmetatable({
    ipairs = function(list) return ipairs(named(list)) end,
    table = tables,
  }, { __index = _G, __newindex = _G })
end

local function upvalue(fn, wanted)
  for i = 1, 60 do
    local name, value = debug.getupvalue(fn, i)
    if not name then return nil end
    if name == wanted then return value end
  end
end

-- The test's stops, in order: { id = , run = function(game) }.
function EnginePart.stops(path, menuRows)
  local chunk = assert(loadfile(path))
  setfenv(chunk, EnginePart.globals(menuRows))
  local stops = upvalue(chunk(), "BEATS")
  assert(type(stops) == "table" and stops[1], path .. ": no list of stops (BEATS); did the engine change its tests?")
  assert(stops[1].id == "start", path .. ": its first stop is " .. tostring(stops[1].id) .. ", not \"start\"")
  return stops
end

return EnginePart
