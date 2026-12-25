-- The save as a boss should find it: Advance Challenge's options and the
-- badges chosen for one battle, put on it and taken off again.
local Setup = {}
Setup.__index = Setup

Setup.OPTIONS = { "difficulty", "trainerDex" }

-- marks: src/Marks.lua's.  exports(): Advance Challenge's.
function Setup.new(marks, exports)
  return setmetatable({ marks = marks, exports = exports, choice = {} }, Setup)
end

-- What a battle would find: what was chosen, the save's own where nothing
-- was.
function Setup:value(key)
  if self.choice[key] ~= nil then return self.choice[key] end
  if key == "badges" then return self.marks:badgeCount() end
  return self.exports().options()[key]
end

function Setup:copy()
  local out = {}
  for key, value in pairs(self.choice) do out[key] = value end
  return out
end

local function putBadges(marks, wanted)
  for i, on in ipairs(wanted) do
    if marks:badge(i) ~= on then marks:setBadge(i, on) end
  end
end

-- Puts `choice` on the save; answers what takes it off, once.
function Setup:apply(choice)
  local exports, marks = self.exports(), self.marks
  local options, badges, wanted, undone = {}, {}, {}, false
  for _, key in ipairs(Setup.OPTIONS) do options[key] = exports.options()[key] end
  for i = 1, marks.BADGES do
    badges[i] = marks:badge(i)
    wanted[i] = badges[i]
    if choice.badges then wanted[i] = i <= choice.badges end
  end
  for _, key in ipairs(Setup.OPTIONS) do if choice[key] then exports.setOption(key, choice[key]) end end
  putBadges(marks, wanted)
  return function()
    if undone then return end
    undone = true
    for _, key in ipairs(Setup.OPTIONS) do exports.setOption(key, options[key]) end
    putBadges(marks, badges)
  end
end

-- `run()` with `choice` on, and off again even when it fails.
function Setup:during(choice, run)
  local undo = self:apply(choice)
  local ok, result = pcall(run)
  undo()
  if not ok then error(result, 0) end
  return result
end

return Setup
