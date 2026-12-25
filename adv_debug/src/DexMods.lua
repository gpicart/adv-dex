-- The mods of the Advance Dex pack as one, for their page (src/DexPage.lua):
-- the options of those that are installed, in the order of the game's
-- ADVANCE DEX page, and what their tests offer.
local DexMods = {}

DexMods.IDS = { "adv_wild", "adv_dexnav", "adv_pokedex", "adv_evos", "adv_shiny" }

-- Puts one mod's options and tests in `all`; `owner` says whose each key is.
local function join(all, owner, exports)
  for _, row in ipairs(exports.Settings.ROWS) do
    all.Settings.ROWS[#all.Settings.ROWS + 1], owner[row.key] = row, exports
  end
  for name, test in pairs(exports.tests or {}) do all.tests[name] = test end
  all.legends = all.legends or exports.legends
end

-- `find(id)` is mod.find.  Exports as one mod has them (src/ModPage.lua), nil
-- when none of them is there.
function DexMods.exports(find)
  local all, owner = { Settings = { ROWS = {} }, tests = {} }, {}
  for _, id in ipairs(DexMods.IDS) do
    local other = find(id)
    if other and other.exports then join(all, owner, other.exports) end
  end
  if not next(owner) then return nil end
  table.sort(all.Settings.ROWS, function(a, b) return a.place < b.place end)
  function all.option(key) return owner[key] and owner[key].option(key) end
  function all.options()
    local out = {}
    for key, exports in pairs(owner) do out[key] = exports.option(key) end
    return out
  end
  function all.setOption(key, value) owner[key].setOption(key, value) end
  return all
end

return DexMods
