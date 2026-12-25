-- Clock: the hour and the minute of Ruby, Sapphire and Emerald, and what
-- they decide.  FireRed and LeafGreen have no clock, so no row.
local MODULE = ...
local List = require(MODULE:gsub("Clock$", "List"))
local Number = require(MODULE:gsub("Clock$", "Number"))

local Clock = {}

Clock.ORDER = 45

function Clock.text(time) return ("%02d:%02d"):format(time.hours, time.minutes) end

-- Shoal Cave's tide, set by the game when the player comes in.
function Clock.highTide(hour) return hour < 3 or (hour >= 9 and hour < 15) or hour >= 21 end

-- The game's day for friendship evolutions starts at noon.
function Clock.evolution(hour) return hour >= 12 and "Espeon" or "Umbreon" end

-- The same day at another time.  Berries count from the new time: they
-- neither jump ahead nor wait for the clock to catch up.
function Clock.set(parts, hour, minute)
  local session = parts.Runtime.getSession()
  local days = parts.Rtc.calcLocalTime(session).days
  parts.Rtc.calcLocalTimeOffset(session, days, hour, minute, 0)
  if session.lastBerryTreeUpdate then session.lastBerryTreeUpdate = parts.Rtc.calcLocalTime(session) end
end

local function numberRow(menu, touch, opts)
  return { label = opts.label, value = opts.value, action = function()
    menu:push(Number.new({ title = "Clock", label = opts.label, value = opts.value, min = 0, max = opts.max,
      big = opts.big, onSet = function(value)
        touch()
        opts.set(value)
      end }))
  end }
end

-- Advance Day has Eevee go by its own hour, but on REAL.
local function evolution(hour, day)
  if not day or day.length() == "real" then return Clock.evolution(hour) end
  return (day.isNight() and "Umbreon" or "Espeon") .. ", by Advance Day"
end

local function rows(menu, parts, touch, day)
  local now = parts.Rtc.calcLocalTime(parts.Runtime.getSession())
  return {
    numberRow(menu, touch, { label = "Hour", value = now.hours, max = 23, big = 6,
      set = function(hour) Clock.set(parts, hour, now.minutes) end }),
    numberRow(menu, touch, { label = "Minute", value = now.minutes, max = 59, big = 10,
      set = function(minute) Clock.set(parts, now.hours, minute) end }),
    { label = "Shoal Cave, on entering", value = Clock.highTide(now.hours) and "High tide" or "Low tide" },
    { label = "Eevee, by friendship", value = evolution(now.hours, day) },
  }
end

-- `advDay()` answers adv_day's exports, nil without it.
function Clock.install(menu, parts, touch, advDay)
  local function session() return parts.Runtime.getSession() end
  menu:add({ order = Clock.ORDER, label = "Clock",
    shown = function() return parts.Rtc.enabled(session()) end,
    value = function() return Clock.text(parts.Rtc.calcLocalTime(session())) end,
    action = function()
      menu:push(List.new({ title = "Clock", rows = function() return rows(menu, parts, touch, advDay()) end }))
    end })
end

return Clock
