-- What happened at each stop: a line on screen as it ends, and a table in a
-- file written again at every stop, so a run that is cut short leaves it.
local Levels = require("tools.story.fair.levels")
local Report = {}
Report.__index = Report

function Report.new(path, title)
  return setmetatable({ path = path, title = title, rows = {}, seconds = 0, passes = 0, failures = 0 }, Report)
end

-- The table as Lua source and back, for a run that goes on in another one.
function Report:keep(path)
  local file = assert(io.open(path, "w"))
  file:write("return {\n")
  for _, row in ipairs(self.rows) do
    file:write("  {")
    for key, value in pairs(row) do
      if type(value) == "table" then
        file:write(key, " = {")
        for _, item in ipairs(value) do file:write(("%q, "):format(item)) end
        file:write("}, ")
      else
        file:write(key, " = ", type(value) == "string" and ("%q"):format(value) or tostring(value), ", ")
      end
    end
    file:write("},\n")
  end
  file:write("}\n")
  file:close()
end

function Report:recall(path)
  self.rows = dofile(path)
  for _, row in ipairs(self.rows) do
    self.passes, self.failures = self.passes + row.passes, self.failures + #row.failed
    self.seconds = self.seconds + row.seconds
  end
end

function Report:open(id)
  self.row = { id = id, passes = 0, failed = {}, given = {}, lost = {} }
  self.rows[#self.rows + 1] = self.row
end

function Report:pass() self.row.passes = self.row.passes + 1; self.passes = self.passes + 1 end

function Report:fail(what)
  self.row.failed[#self.row.failed + 1] = what
  self.failures = self.failures + 1
end

-- The stop is played again: what the lost go passed or failed does not count.
function Report:restart()
  local row = self.row
  self.passes, self.failures = self.passes - row.passes, self.failures - #row.failed
  row.passes, row.failed = 0, {}
end

function Report:gave(what) self.row.given[#self.row.given + 1] = what end

-- Whether a check is about the team the engine's tests bring, not the bot's.
function Report:ignored(line)
  for _, words in ipairs(self.ignores or {}) do
    if line:find(words, 1, true) then return true end
  end
  return false
end

-- Counts the checks of the engine's tests, which only print them.
function Report:read(line)
  if not self.row then return end
  if line:sub(1, 5) == "PASS " then self:pass() end
  if line:sub(1, 5) == "FAIL " and not self:ignored(line) then self:fail(line:sub(6)) end
end

-- `state` is where the game stands: map, badges, level, memory.
function Report:close(seconds, state)
  local row = self.row
  row.seconds = seconds
  self.seconds = self.seconds + seconds
  for key, value in pairs(state) do row[key] = value end
  self:write()
  return Report.line(row)
end

function Report.line(row)
  return ("%-4s %-18s %4ds  %d badges  lead Lv %s  %s  %d checks, %d failed  %d MB"):format(
    #row.failed == 0 and "ok" or "FAIL", row.id, row.seconds, row.badges or 0, row.level or "-",
    row.map or "-", row.passes + #row.failed, #row.failed, row.memory or 0)
end

function Report:summary()
  return ("%d stops, %d checks, %d failed, %d s"):format(
    #self.rows, self.passes + self.failures, self.failures, self.seconds)
end

local function details(out, rows, key, title)
  local any = false
  for _, row in ipairs(rows) do
    for _, what in ipairs(row[key]) do
      if not any then out[#out + 1] = "\n## " .. title .. "\n" end
      any = true
      out[#out + 1] = ("- `%s`: %s"):format(row.id, (what:gsub("\n", " ")))
    end
  end
end

function Report:text()
  local out = { "# " .. self.title, "", self:summary(), "",
    "| Stop | Seconds | Badges | Lead | Map | Checks | Failed |", "| --- | --- | --- | --- | --- | --- | --- |" }
  for _, row in ipairs(self.rows) do
    out[#out + 1] = ("| %s | %s | %s | %s | %s | %d | %d |"):format(row.id, row.seconds or "-", row.badges or "-",
      row.level or "-", row.map or "-", row.passes + #row.failed, #row.failed)
  end
  for _, line in ipairs(Levels.table(self.rows)) do out[#out + 1] = line end
  details(out, self.rows, "failed", "Failed")
  details(out, self.rows, "lost", "Lost by the fair team")
  details(out, self.rows, "given", "Given to the bot")
  return table.concat(out, "\n") .. "\n"
end

function Report:write()
  local file = assert(io.open(self.path, "w"))
  file:write(self:text())
  file:close()
end

return Report
