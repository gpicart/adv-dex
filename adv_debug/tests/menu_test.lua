-- The menu's pages: the list's keys, tabs and footer, the number page, the
-- open pages and the row in START.
local Kit = dofile("adv_debug/tests/kit.lua")
local t = Kit.new()
local List, Number, Menu = Kit.module("List"), Kit.module("Number"), Kit.module("Menu")

local function press(page, key) return page:keys(function(asked) return asked == key end) end

-- A long list.
local function numbers(n)
  local rows = {}
  for i = 1, n do rows[i] = { label = "Row " .. i } end
  return rows
end
local page = List.new({ title = "Long", rows = function() return numbers(30) end })
local _, view = page:area()
t.equal(view, 11, "rows that fit with no tabs")
press(page, "up")
t.equal(page.index, 30, "up from the first goes to the last")
t.equal(page.scroll, 30 - view, "and the list scrolls to it")
press(page, "down")
t.equal(page.index, 1, "down from the last goes to the first")
press(page, "right")
t.equal(page.index, 1 + view, "right turns a page")
press(page, "left")
t.equal(page.index, 1, "left turns it back")
t.equal(press(page, "a"), false, "A on a row with no action does nothing")
t.equal(press(page, "b"), "back", "B goes back")
t.equal(page:layout()[1].w, 240, "the page fills the screen")

-- Fewer rows than before: the cursor stays on one.
local count = 5
page = List.new({ title = "Short", rows = function() return numbers(count) end, index = 5 })
count = 2
page:refresh()
t.equal(page.index, 2, "the cursor stays inside a list that got shorter")
count = 0
page:refresh()
t.equal(page.index, 1, "and in an empty one")
press(page, "up")
t.equal(page.index, 1, "an empty list has nowhere to go")

-- Tabs.
local seen
page = List.new({ title = "Tabs", tabs = { "One", "Two" }, onTab = function(i) seen = i end,
  rows = function(list) return { { label = "of tab " .. list.tab } } end })
press(page, "r")
t.equal(page.rows[1].label, "of tab 2", "R shows the next tab")
press(page, "select")
t.equal(seen, 1, "SELECT goes round")
press(page, "l")
t.equal(page.tab, 2, "L goes back, round too")

-- An action that fails, and the footer.
page = List.new({ title = "Fails", rows = function()
  return { { label = "x", action = function() error("no such map", 0) end } }
end })
t.equal(press(page, "a"), true, "A runs the row")
t.equal(page.note, "Failed: no such map", "a failure is on the footer")
for _ = 1, List.NOTE_FRAMES do page:tick() end
t.equal(page.note, nil, "and goes after a moment")

-- The number page.
local set
local number = Number.new({ title = "Level", label = "Level", value = 100, min = 1, max = 100,
  onSet = function(v) set = v end })
press(number, "up")
t.equal(number.rows[1].value, "1", "up from the most goes to the least")
press(number, "right")
t.equal(number.rows[1].value, "11", "right adds ten")
t.equal(press(number, "a"), "back", "A closes it")
t.equal(set, 11, "and sets the value")
set = nil
press(number, "b")
t.equal(set, nil, "B sets nothing")

-- The menu over the engine's layers.
local log = {}
local menu = Menu.new({
  open = function(layer) log[#log + 1] = "open " .. layer end,
  close = function(layer) log[#log + 1] = "close " .. layer end,
  leave = function() log[#log + 1] = "leave" end,
  sound = function() end,
})
menu:add({ order = 90, label = "Last" })
menu:add({ order = 10, label = "First", value = function() return "now" end, action = function()
  menu:push(List.new({ title = "Inner", rows = function() return {} end }))
end })
menu:open()
t.equal(menu:top().rows[1].label, "First", "the rows go by their order")
t.equal(menu:top().rows[1].value, "now", "with their value")
menu:handleInput(Kit.pad("a"))
t.equal(menu:top().title, "Inner", "A opens the row's page")
menu:handleInput(Kit.pad("b"))
t.equal(menu:top().title, "Debug", "B goes back to the first")
menu:handleInput(Kit.pad("b"))
t.equal(table.concat(log, ","), "open adv_debug,close adv_debug", "and B there closes the menu")
menu:open()
menu:leave()
t.equal(log[#log], "leave", "leave closes START too")
t.equal(menu:top(), nil, "with no page open")

-- The START row.
local hook, priority
menu:install({ wrap = function(_, name, fn, p) if name == "ui.start_menu.items" then hook, priority = fn, p end end })
local items = hook(function(_, list) return list end, {}, { { id = "exit" } })
t.equal(items[2].label, "DEBUG", "DEBUG is START's last row")
t.equal(priority, 1000, "whatever other mods add")
t.finish()
