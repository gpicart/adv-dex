-- A page for one of the adv_* mods: its options, changed in place, and its
-- tests.  A mod that is not installed has no row.
--
-- The three mods keep their options with the same shape:
--   exports.Settings.ROWS   { key, label, values = { { value, label } ... } }
--   exports.options()       the values by key
--   exports.setOption(key, value)
local MODULE = ...
local List = require(MODULE:gsub("ModPage$", "List"))

local ModPage = {}

ModPage.TABS = { "Options", "Tests" }

local function labelOf(row, value)
  for _, pair in ipairs(row.values) do
    if pair[1] == value then return pair[2] end
  end
  return tostring(value)
end

-- Every value of an option; A picks one and goes back.
local function openValues(menu, exports, touch, row)
  local now, index = exports.options()[row.key], 1
  for i, pair in ipairs(row.values) do if pair[1] == now then index = i end end
  menu:push(List.new({
    title = row.label, hint = "A: set   B: back", index = index,
    rows = function()
      local rows = {}
      for i, pair in ipairs(row.values) do
        rows[i] = { label = pair[2], value = pair[1] == now and "Now" or nil, colour = "green",
          action = function()
            touch()
            exports.setOption(row.key, pair[1])
            menu:back()
          end }
      end
      return rows
    end,
  }))
end

-- With two values A changes to the other; with more it opens them.
local function pick(menu, exports, touch, row)
  if #row.values > 2 then return openValues(menu, exports, touch, row) end
  local now = exports.options()[row.key]
  touch()
  exports.setOption(row.key, now == row.values[1][1] and row.values[2][1] or row.values[1][1])
end

function ModPage.optionRows(menu, exports, touch)
  local rows, now = {}, exports.options()
  for i, row in ipairs(exports.Settings.ROWS) do
    rows[i] = { label = row.label, value = labelOf(row, now[row.key]),
      action = function() pick(menu, exports, touch, row) end }
  end
  return rows
end

-- `find(id)` is mod.find.  `page` = { id, order, label, tests(exports) },
-- `tests` answering the rows of the second tab.
function ModPage.install(menu, find, touch, page)
  local tab = 1
  local function exports()
    local other = find(page.id)
    return other and other.exports
  end
  menu:add({
    order = page.order, label = page.label, shown = function() return exports() ~= nil end,
    action = function()
      menu:push(List.new({
        title = page.label, tabs = ModPage.TABS, tab = tab, onTab = function(i) tab = i end,
        hint = "A: change   SELECT: tab   B: back",
        empty = "This version of the mod has none",
        rows = function(list)
          if list.tab == 1 then return ModPage.optionRows(menu, exports(), touch) end
          return page.tests(exports())
        end,
      }))
    end,
  })
end

return ModPage
