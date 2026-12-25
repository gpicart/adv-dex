-- The option sets a game is played with (STORY_OPTIONS).
local Options = {}

-- Each option by its key, in whichever mod has it.
Options.ULTRA = { difficulty = "ultra", trainerAi = "sharp", levelScaling = "all", levelCap = "on" }

-- What a set asks of one row: a value, or nil to leave it as it comes.
local function wanted(set, row)
  if set == "ultra" then return Options.ULTRA[row.key] end
  local last = row.values[#row.values]
  return type(last) == "table" and last[1] or last
end

-- Applies the set through the mods' exports; answers what it changed.
--   default   as they come
--   all       each option on its last value, the farthest from the game's
--   ultra     the hardest trainers, everything else as it comes
function Options.apply(set, exports)
  if set == "default" then return {} end
  assert(set == "all" or set == "ultra", "no option set called " .. set .. ": default, all or ultra")
  local done = {}
  for id, mod in pairs(exports) do
    for _, row in ipairs(type(mod) == "table" and mod.setOption and mod.Settings and mod.Settings.ROWS or {}) do
      local value = wanted(set, row)
      if value ~= nil then
        mod.setOption(row.key, value)
        done[#done + 1] = ("%s.%s = %s"):format(id, row.key, value)
      end
    end
  end
  table.sort(done)
  return done
end

return Options
