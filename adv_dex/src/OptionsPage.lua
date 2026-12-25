-- The ADVANCE DEX page of the game's OPTIONS screen.
--
-- The rows go in through the `ui.options.rows` hook.  The Gen 3 OPTIONS
-- screens gather rows into pages from one table, src/ui/game3/option_rows.lua
-- `GROUPS` (and `ORDER` for where a page's row sits); no hook adds a page,
-- so the mod adds its own entry there (permission engine_internals).  The
-- row sits after BATTLE OPTIONS, and after Advance Challenge's page when
-- that mod is there, whichever of the two loads first.
local OptionsPage = {}

OptionsPage.GROUP_ID = "group.adv_dex"
OptionsPage.LABEL = "ADVANCE DEX"
OptionsPage.AFTER = { ["group.battle"] = true, ["group.adv_challenge"] = true }
OptionsPage.ROW_PREFIX = "adv_dex."

function OptionsPage.rowId(key)
  return OptionsPage.ROW_PREFIX .. key
end

local function hasPage(Rows)
  for _, g in ipairs(Rows.GROUPS) do
    if g.id == OptionsPage.GROUP_ID then return true end
  end
  return false
end

-- Where the page's row goes in ORDER: after the last of AFTER, else last.
local function placeIn(order)
  local at = #order + 1
  for i, id in ipairs(order) do
    if OptionsPage.AFTER[id] then at = i + 1 end
  end
  return at
end

-- Adds the page to the engine's table once.  `Rows` is the engine module
-- (passed in so the tests can hand a copy).  Returns true when it is there.
function OptionsPage.install(Rows, Settings)
  if type(Rows) ~= "table" or type(Rows.GROUPS) ~= "table" or type(Rows.ORDER) ~= "table" then
    return false
  end
  if hasPage(Rows) then return true end
  local members = {}
  for _, row in ipairs(Settings.ROWS) do members[#members + 1] = OptionsPage.rowId(row.key) end
  Rows.GROUPS[#Rows.GROUPS + 1] = { id = OptionsPage.GROUP_ID, label = OptionsPage.LABEL, members = members }
  table.insert(Rows.ORDER, placeIn(Rows.ORDER), OptionsPage.GROUP_ID)
  return true
end

-- The rows, appended to the list the hook is given.  `store` is the mod's
-- save bucket (mod.save), `allowed` as in Settings.step; `notice(key)`, when
-- given, answers what a row shows in place of its value, or nil.
function OptionsPage.append(rows, Settings, store, allowed, notice)
  for _, row in ipairs(Settings.ROWS) do
    local key = row.key
    rows[#rows + 1] = {
      id = OptionsPage.rowId(key),
      label = row.label,
      value = function() return notice and notice(key) or Settings.label(store, key) end,
      step = function(_, dir) return Settings.step(store, key, dir, allowed) end,
    }
  end
  return rows
end

return OptionsPage
