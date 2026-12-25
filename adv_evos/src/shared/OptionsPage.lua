-- The ADVANCE DEX page of the game's OPTIONS screen, one for all the mods of
-- the pack: each adds its rows to it, and they show in the same order
-- whichever are installed and whichever loads first.
--
-- The rows go in through the `ui.options.rows` hook.  The Gen 3 OPTIONS
-- screens gather rows into pages from one table, src/ui/game3/option_rows.lua
-- `GROUPS` (and `ORDER` for where a page's row sits); no hook adds a page,
-- so the first mod to load adds the entry there (permission engine_internals).
-- The page's row sits after BATTLE OPTIONS, and after Advance Challenge's page
-- when that mod is there, whichever of the two loads first.
local OptionsPage = {}

OptionsPage.GROUP_ID = "group.adv_dex"
OptionsPage.LABEL = "ADVANCE DEX"
OptionsPage.AFTER = { ["group.battle"] = true, ["group.adv_challenge"] = true }
OptionsPage.ROW_PREFIX = "adv_dex."

function OptionsPage.rowId(key)
  return OptionsPage.ROW_PREFIX .. key
end

-- Where the page's row goes in ORDER: after the last of AFTER, else last.
local function placeIn(order)
  local at = #order + 1
  for i, id in ipairs(order) do
    if OptionsPage.AFTER[id] then at = i + 1 end
  end
  return at
end

-- The page's entry in the engine's table, made the first time.
local function pageOf(Rows)
  for _, group in ipairs(Rows.GROUPS) do
    if group.id == OptionsPage.GROUP_ID then return group end
  end
  local page = { id = OptionsPage.GROUP_ID, label = OptionsPage.LABEL, members = {} }
  Rows.GROUPS[#Rows.GROUPS + 1] = page
  table.insert(Rows.ORDER, placeIn(Rows.ORDER), OptionsPage.GROUP_ID)
  return page
end

-- Puts the mod's rows in the page.  `Rows` is the engine module (passed in so
-- the tests can hand a copy).  Returns true when they are there.
function OptionsPage.install(Rows, Settings)
  if type(Rows) ~= "table" or type(Rows.GROUPS) ~= "table" or type(Rows.ORDER) ~= "table" then
    return false
  end
  local members, there = pageOf(Rows).members, {}
  for _, id in ipairs(members) do there[id] = true end
  for _, row in ipairs(Settings.ROWS) do
    local id = OptionsPage.rowId(row.key)
    if not there[id] then members[#members + 1] = id end
  end
  return true
end

-- Before the first row of the page that goes after it, else last.
local function insert(rows, row)
  for i, other in ipairs(rows) do
    if other.advDexPlace and other.advDexPlace > row.advDexPlace then return table.insert(rows, i, row) end
  end
  rows[#rows + 1] = row
end

-- The mod's rows, put in the list the hook is given.  `store` is the mod's
-- save bucket (mod.save), `allowed` as in Settings.step; `notice(key)`, when
-- given, answers what a row shows in place of its value, or nil.
function OptionsPage.append(rows, Settings, store, allowed, notice)
  for _, row in ipairs(Settings.ROWS) do
    local key = row.key
    insert(rows, {
      id = OptionsPage.rowId(key),
      label = row.label,
      advDexPlace = row.place,
      value = function() return notice and notice(key) or Settings.label(store, key) end,
      step = function(_, dir) return Settings.step(store, key, dir, allowed) end,
    })
  end
  return rows
end

-- Both, for `mod`.  `Rows` may be nil, off a Gen 3 boot.
function OptionsPage.add(mod, Rows, Settings, allowed, notice)
  if Rows then OptionsPage.install(Rows, Settings) end
  mod.hooks:wrap("ui.options.rows", function(next, game, rows)
    rows = next(game, rows)
    if type(rows) ~= "table" then return rows end
    return OptionsPage.append(rows, Settings, mod.save, allowed, notice)
  end)
end

return OptionsPage
