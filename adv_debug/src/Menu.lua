-- The debug menu: DEBUG at the end of START, its first page and the pages
-- open over it.
--
-- It is one layer of the engine's menus.  A part of the mod adds its row
-- with Menu:add{ order, label, value(), action(list), shown() } (`shown`,
-- when given, says whether the row is there) and opens its own
-- pages with Menu:push(page).
local MODULE = ...
local List = require(MODULE:gsub("Menu$", "List"))
local Look = require(MODULE:gsub("Menu$", "Look"))

local Menu = {}
Menu.__index = Menu

Menu.LAYER = "adv_debug"
Menu.LABEL = "DEBUG"
-- Outermost on START, so the row is the last one whatever other mods add.
Menu.PRIORITY = 1000

-- env = { open(layer, screen), close(layer), leave() (START too),
-- sound(name), touch() (src/Backup.lua) }
function Menu.new(env)
  return setmetatable({ env = env, entries = {}, pages = {} }, Menu)
end

function Menu:add(entry)
  self.entries[#self.entries + 1] = entry
  table.sort(self.entries, function(a, b) return a.order < b.order end)
end

local function rootRows(self)
  local rows = {}
  for _, entry in ipairs(self.entries) do
    if not entry.shown or entry.shown() then
      rows[#rows + 1] = { label = entry.label, value = entry.value and entry.value(), action = entry.action }
    end
  end
  return rows
end

function Menu:top() return self.pages[#self.pages] end

function Menu:push(page) self.pages[#self.pages + 1] = page end

-- One page back; from the first one, back to START.
function Menu:back()
  self.pages[#self.pages] = nil
  local page = self:top()
  if page then page:refresh() else self.env.close(Menu.LAYER) end
end

-- A change to the save: its copy first (env.touch), then `change()`, which
-- answers false and why when it cannot.  Says `note` or that reason on
-- `list`; answers whether it changed.
function Menu:edit(list, change, note)
  self.env.touch()
  local ok, why = change()
  if ok == false then
    list:say("Cannot: " .. tostring(why), "red")
    return false
  end
  if note then list:say(note) end
  return true
end

-- The same from a page that picks something: it goes back and the page
-- under it says it.
function Menu:choose(list, change, note)
  if not self:edit(list, change) then return end
  self:back()
  if note then self:top():say(note) end
end

-- Out of every menu, to the map.
function Menu:leave()
  self.pages = {}
  self.env.close(Menu.LAYER)
  self.env.leave()
end

function Menu:handleInput(input)
  local page = self:top()
  if not page then return end
  local did = page:keys(function(key) return input:wasPressed(key) end)
  if did then self.env.sound("SE_SELECT") end
  if did == "back" then self:back() end
end

function Menu:draw()
  local page = self:top()
  if not page then return end
  page:tick()
  Look.draw(page:layout())
end

function Menu:open()
  self.pages = {}
  self:push(List.new({ title = "Debug", hint = "A: open   B: close", rows = function() return rootRows(self) end }))
  self.env.open(Menu.LAYER, {
    draw = function() self:draw() end,
    handleInput = function(input) self:handleInput(input) end,
  })
end

function Menu:install(hooks)
  hooks:wrap("ui.start_menu.items", function(next, game, items)
    items = next(game, items)
    if type(items) ~= "table" then return items end
    items[#items + 1] = { id = Menu.LAYER, label = Menu.LABEL, onSelect = function() self:open() end }
    return items
  end, Menu.PRIORITY)
end

return Menu
