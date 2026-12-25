-- The page every screen of the debug menu is made of:
--
--   the bar     the page's name in white, DEV MOD in gold at the right
--   the tabs    (a page with tabs) a strip under the bar; L, R and SELECT
--               step through them
--   the rows    the label at the left, the value now in grey at the right;
--               the picked one is highlighted
--   the footer  the keys, or for a moment what the last action did
--
-- Up and down step a row, and go round at the ends; left and right turn a
-- page, A runs the row, B goes back.  src/Menu.lua holds the open pages.
-- Pure: it draws nothing itself, `layout` answers a draw list (src/Look.lua).
local MODULE = ...
local Look = require(MODULE:gsub("List$", "Look"))
local SmallFont = require(MODULE:gsub("List$", "SmallFont"))

local List = {}
List.__index = List

List.BAR_H, List.TABS_H, List.ROW_H, List.FOOT_Y = 14, 14, 11, 147
List.LEFT, List.RIGHT = 9, 232
List.BADGE = "DEV MOD"
List.NOTE_FRAMES = 120
List.HINT = "A: open   B: back"

-- opts: title; rows (a function(list) answering them, asked again after
-- every action, so a value is always the one now); tabs (labels), tab,
-- onTab(i); hint; empty (the text of a page with no rows); index;
-- onStart(list, row), what START does on the picked row.
-- A row: { label, value, colour (a name of Look.COL), action(list, row) }, or
-- `pips` in place of `value`: a list of booleans, a mark each.  `rule`: a line
-- over it, where a group starts.
function List.new(opts)
  local self = setmetatable({
    title = opts.title, rowsOf = opts.rows, tabs = opts.tabs, tab = opts.tab or 1, onTab = opts.onTab,
    onStart = opts.onStart,
    hint = opts.hint or List.HINT, empty = opts.empty or "Nothing here", index = opts.index or 1, scroll = 0,
  }, List)
  self:refresh()
  return self
end

-- Where the rows start, and how many fit.
function List:area()
  local y = List.BAR_H + (self.tabs and List.TABS_H or 0) + 3
  return y, math.floor((List.FOOT_Y - y + 1) / List.ROW_H)
end

-- The least scroll that keeps `index` in view.
function List.scrollFor(index, scroll, total, view)
  if index <= scroll then scroll = index - 1
  elseif index > scroll + view then scroll = index - view end
  return math.max(0, math.min(scroll, total - view))
end

function List:pick(index)
  local total, _, view = #self.rows, self:area()
  self.index = math.max(1, math.min(index, total))
  self.scroll = List.scrollFor(self.index, self.scroll, total, view)
end

function List:refresh()
  self.rows = self.rowsOf(self) or {}
  self:pick(self.index)
end

-- What the footer says for a moment.
function List:say(text, colour)
  self.note, self.noteColour, self.noteFrames = text, colour or "green", List.NOTE_FRAMES
end

function List:tick()
  if not self.note then return end
  self.noteFrames = self.noteFrames - 1
  if self.noteFrames <= 0 then self.note = nil end
end

local function stepTab(self, by)
  self.tab = (self.tab - 1 + by) % #self.tabs + 1
  self.index, self.scroll = 1, 0
  if self.onTab then self.onTab(self.tab) end
  self:refresh()
end

-- An action that fails says why on the footer, and the menu stays.
local function run(self, row, action)
  local ok, why = pcall(action, self, row)
  if not ok then self:say("Failed: " .. tostring(why), "red") end
  self:refresh()
end

local function move(self, pressed)
  local total, _, view = #self.rows, self:area()
  if pressed("up") then self:pick(self.index > 1 and self.index - 1 or total)
  elseif pressed("down") then self:pick(self.index < total and self.index + 1 or 1)
  elseif pressed("left") then self:pick(self.index - view)
  elseif pressed("right") then self:pick(self.index + view)
  else return false end
  return true
end

-- One frame's keys, `pressed(key)`.  Answers "back" for B, true when a key
-- did something.
function List:keys(pressed)
  if pressed("b") then return "back" end
  local row = self.rows[self.index]
  local action = row and (pressed("a") and row.action or pressed("start") and self.onStart)
  if action then
    run(self, row, action)
    return true
  end
  if self.tabs and #self.tabs > 1 then
    local by = pressed("l") and -1 or (pressed("r") or pressed("select")) and 1
    if by then stepTab(self, by) return true end
  end
  return move(self, pressed)
end

-- ------------------------------------------------------------ the layout

local function layoutBar(self, out)
  Look.rect(out, "paper", 0, 0, Look.W, Look.H)
  Look.rect(out, "bar", 0, 0, Look.W, List.BAR_H)
  Look.text(out, Look.fit(self.title, 180), 6, 4, "white")
  Look.textRight(out, List.BADGE, Look.W - 4, 4, "gold")
end

local function layoutTabs(self, out)
  Look.rect(out, "panel", 0, List.BAR_H, Look.W, List.TABS_H)
  local x = 6
  for i, label in ipairs(self.tabs) do
    local w = SmallFont.width(label) + 8
    if i == self.tab then Look.rect(out, "picked", x, List.BAR_H + 1, w, List.TABS_H - 2) end
    Look.text(out, label, x + 4, List.BAR_H + 4, i == self.tab and "ink" or "grey")
    x = x + w + 3
  end
end

local function layoutRow(out, row, y, picked)
  if picked then Look.hot(out, y - 2, List.ROW_H) end
  if row.rule then Look.rect(out, "rule", List.LEFT, y - 3, List.RIGHT - List.LEFT, 1) end
  local label = Look.fit(row.label, List.RIGHT - List.LEFT)
  Look.text(out, label, List.LEFT, y, "ink")
  if row.pips then return Look.pips(out, row.pips, List.RIGHT, y) end
  if row.value == nil then return end
  local room = List.RIGHT - List.LEFT - SmallFont.width(label) - 8
  Look.textRight(out, Look.fit(row.value, room), List.RIGHT, y, row.colour or "grey")
end

local function layoutRows(self, out)
  local top, view = self:area()
  for k = 1, view do
    local i = self.scroll + k
    if self.rows[i] then layoutRow(out, self.rows[i], top + (k - 1) * List.ROW_H, i == self.index) end
  end
  if #self.rows == 0 then Look.text(out, self.empty, List.LEFT, top, "grey") end
  if self.scroll > 0 then Look.glyph(out, Look.UP, Look.W - 8, top - 1) end
  if self.scroll + view < #self.rows then Look.glyph(out, Look.DOWN, Look.W - 8, List.FOOT_Y - 6) end
end

local function layoutFoot(self, out)
  Look.rect(out, "panel", 0, List.FOOT_Y, Look.W, Look.H - List.FOOT_Y)
  Look.rect(out, "rule", 0, List.FOOT_Y, Look.W, 1)
  Look.text(out, Look.fit(self.note or self.hint, Look.W - 12), 6, List.FOOT_Y + 4,
    self.note and self.noteColour or "grey")
end

function List:layout()
  local out = {}
  layoutBar(self, out)
  if self.tabs then layoutTabs(self, out) end
  layoutRows(self, out)
  layoutFoot(self, out)
  return out
end

return List
