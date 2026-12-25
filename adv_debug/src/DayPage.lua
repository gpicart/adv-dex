-- Advance Day's page: the hour of the sky, set by itself or moved to a part
-- of the day.  With DAY LENGTH on REAL it is the real one and stays.
local MODULE = ...
local Number = require(MODULE:gsub("DayPage$", "Number"))

local DayPage = {}

DayPage.ID, DayPage.ORDER, DayPage.LABEL = "adv_day", 73, "Advance Day"
-- Each part by its name in the mod's part(), and the hour it starts.
DayPage.PARTS = {
  { name = "morning", label = "Go to Morning", hour = 4 },
  { name = "day", label = "Go to Day", hour = 10 },
  { name = "evening", label = "Go to Evening", hour = 18 },
  { name = "night", label = "Go to Night", hour = 20 },
}

-- A row whose `action` moves the clock.
local function movingRow(day, row)
  local action = row.action
  function row.action(list)
    if day.length() == "real" then return list:say("DAY LENGTH is on REAL", "red") end
    action()
  end
  return row
end

local function numberRow(env, day, opts)
  return movingRow(day, { label = opts.label, value = opts.value, action = function()
    env.menu:push(Number.new({ title = DayPage.LABEL, label = opts.label, value = opts.value, min = 0,
      max = opts.max, big = opts.big, onSet = function(value)
        env.touch()
        opts.set(value)
      end }))
  end })
end

local function partRow(env, day, part)
  local now = day.part() == part.name
  return movingRow(day, { label = part.label, value = now and "Now" or ("%d:00"):format(part.hour),
    colour = now and "green" or nil, action = function()
      env.touch()
      day.setTime(part.hour, 0)
    end })
end

-- `day` is adv_day's exports.
local function rows(env, day)
  local hour, minute = day.hour(), day.minute()
  local out = {
    numberRow(env, day, { label = "Hour", value = hour, max = 23, big = 6,
      set = function(value) day.setTime(value, minute) end }),
    numberRow(env, day, { label = "Minute", value = minute, max = 59, big = 10,
      set = function(value) day.setTime(hour, value) end }),
  }
  for _, part in ipairs(DayPage.PARTS) do out[#out + 1] = partRow(env, day, part) end
  return out
end

-- The page, for src/ModPage.lua.
function DayPage.new(menu, touch)
  local env = { menu = menu, touch = touch }
  return { id = DayPage.ID, order = DayPage.ORDER, label = DayPage.LABEL,
    tests = function(day) return rows(env, day) end }
end

return DayPage
