-- The pages that pick a species, a move or a held item out of the
-- src/Catalog.lua lists.  `onPick(id, list)` runs on A.
local MODULE = ...
local List = require(MODULE:gsub("Pickers$", "List"))
local Catalog = require(MODULE:gsub("Pickers$", "Catalog"))

local Pickers = {}

Pickers.HINT = "A: pick   %s: tab   LEFT/RIGHT: page   B: back"

-- opts: title, tabs, rowsOf(tab) (asked once a tab), none (the label of a
-- first row that picks nil), onPick.
local function open(menu, opts)
  local cache = {}
  menu:push(List.new({
    title = opts.title, tabs = opts.tabs, hint = Pickers.HINT:format(menu.env.tabKey()),
    rows = function(list)
      local tab = list.tab
      if cache[tab] then return cache[tab] end
      local rows = opts.none and { { label = opts.none, action = function(l) opts.onPick(nil, l) end } } or {}
      for _, row in ipairs(opts.rowsOf(tab)) do
        rows[#rows + 1] = { label = row.label, value = row.value,
          action = function(l) opts.onPick(row.id, l) end }
      end
      cache[tab] = rows
      return rows
    end,
  }))
end

function Pickers.species(menu, catalog, title, onPick)
  local tabs = {}
  for i, region in ipairs(Catalog.REGIONS) do tabs[i] = region[1] end
  open(menu, { title = title, tabs = tabs, onPick = onPick,
    rowsOf = function(tab) return catalog:speciesRows(tab) end })
end

-- `removable`: whether the first row empties the slot.
function Pickers.move(menu, catalog, species, title, removable, onPick)
  open(menu, { title = title, tabs = { "It learns", "Every move" }, onPick = onPick,
    none = removable and "Remove" or nil,
    rowsOf = function(tab) return tab == 1 and catalog:learnedMoves(species) or catalog:allMoves() end })
end

function Pickers.held(menu, catalog, title, onPick)
  open(menu, { title = title, tabs = { "With an effect", "Every item" }, onPick = onPick, none = "None",
    rowsOf = function(tab) return catalog:holdable(tab == 1) end })
end

return Pickers
