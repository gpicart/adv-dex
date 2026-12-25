-- The mods of a pack as one, for their page (src/ModPage.lua): the options of
-- those that are installed, in the order of the game's own page, and
-- whatever else they export.
local Pack = {}

-- Puts one mod's options and tests in `all`; `owner` says whose each key is.
local function join(all, owner, exports)
  local settings = all.Settings
  for _, row in ipairs(exports.Settings.ROWS) do
    settings.ROWS[#settings.ROWS + 1], settings.byKey[row.key], owner[row.key] = row, row, exports
  end
  for name, test in pairs(exports.tests or {}) do all.tests[name] = test end
end

-- By `place`, where a mod's rows say theirs; one mod alone is in order.
local function sort(rows)
  local at = {}
  for i, row in ipairs(rows) do at[row] = row.place or i end
  table.sort(rows, function(a, b) return at[a] < at[b] end)
end

local function addOptions(all, owner)
  function all.option(key) return owner[key] and owner[key].option(key) end
  function all.options()
    local out = {}
    for key, exports in pairs(owner) do out[key] = exports.option(key) end
    return out
  end
  function all.setOption(key, value) owner[key].setOption(key, value) end
end

-- `all`, answering what it has not with the first of `there` (mods' exports)
-- that has it.
function Pack.any(all, there)
  return setmetatable(all, { __index = function(_, key)
    for _, exports in ipairs(there) do
      if exports[key] ~= nil then return exports[key] end
    end
  end })
end

-- `find(id)` is mod.find, `ids` the pack's mods.  Exports as one mod has them,
-- nil when none of them is there.  Of anything else, the first mod's that
-- has it.
function Pack.exports(find, ids)
  local all, owner, there = { Settings = { ROWS = {}, byKey = {} }, tests = {} }, {}, {}
  for _, id in ipairs(ids) do
    local other = find(id)
    local exports = other and other.exports
    -- The pack itself has no options once its parts are out of it.
    if exports and exports.Settings then
      join(all, owner, exports)
      there[#there + 1] = exports
    end
  end
  if not next(owner) then return nil end
  sort(all.Settings.ROWS)
  addOptions(all, owner)
  return Pack.any(all, there)
end

return Pack
