-- Advance Day's page (src/DayPage.lua), over a stand-in for the mod.
local Kit = dofile("adv_debug/tests/kit.lua")
local t = Kit.new()
local Menu, ModPage, DayPage = Kit.module("Menu"), Kit.module("ModPage"), Kit.module("DayPage")

local touched, hour, minute, length = 0, 22, 40, 72
local day = {
  Settings = { ROWS = {} }, options = function() return {} end,
  hour = function() return hour end, minute = function() return minute end, length = function() return length end,
  part = function() return hour >= 20 and "night" or hour >= 10 and "day" or "morning" end,
  setTime = function(h, m) hour, minute = h, m end,
}
local installed
local menu = Menu.new({ open = function() end, close = function() end, sound = function() end })
local function press(key) menu:handleInput(Kit.pad(key)) end
local function row(label)
  for i, each in ipairs(menu:top().rows) do if each.label == label then return each, i end end
end
local function choose(label)
  local _, index = row(label)
  if not t.check(index, "a row " .. label) then return end
  menu:top():pick(index)
  press("a")
end
local function time() return ("%d:%02d"):format(hour, minute) end

local touch = function() touched = touched + 1 end
ModPage.install(menu, function(id) return id == "adv_day" and installed or nil end, touch, DayPage.new(menu, touch))
menu:open()
t.equal(row("Advance Day"), nil, "no row without the mod")
press("b")
installed = { exports = day }
menu:open()
choose("Advance Day")
press("select")
t.equal(row("Hour").value, 22, "the hour of the sky")
t.equal(row("Go to Night").value, "Now", "and its part")
t.equal(row("Go to Evening").value, "18:00", "the others say when they start")

choose("Go to Morning")
t.equal(time(), "4:00", "to the start of the morning")
t.equal(row("Go to Morning").value, "Now", "which is the part now")
choose("Hour")
press("right")
press("a")
t.equal(time(), "10:00", "six hours on")
choose("Minute")
press("down")
press("a")
t.equal(time(), "10:59", "the minute alone")
t.equal(touched, 3, "the save is copied before each")

length = "real"
for _, label in ipairs({ "Hour", "Minute", "Go to Night" }) do choose(label) end
t.equal(time(), "10:59", "REAL: the hour stays")
t.check(row("Go to Night"), "and no page opens")
t.finish()
