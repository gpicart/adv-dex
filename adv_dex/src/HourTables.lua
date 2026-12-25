-- TIME OF DAY in the running game: the slots a map plays with at this hour,
-- for src/Wild.lua to put in the game's table while it rolls.
local HourTables = {}

-- Rock Smash stays as it is.
local LEFT_OUT = { rocks = true }
-- The parts a chance is measured in.
local GRAIN = 4096

-- The slots of one area with their weights: the game's own, and the guests'
-- for the share of encounters that are with them.
local function rowsOf(area, own, guests, guestShare)
  local rows = {}
  local function add(slots, share)
    for i, odds in ipairs(area.odds) do
      local slot = slots and slots[area.from + i - 1]
      if slot then rows[#rows + 1] = { slot = slot, weight = odds * share } end
    end
  end
  add(own, guests and 1 - guestShare or 1)
  if guests then add(guests, guestShare) end
  return rows
end

-- Every area's plan (Hours.plan) by its key, for the map of `header`.
local function plansOf(m, env, header, guests, hour)
  local out = {}
  for _, area in ipairs(m.Guests.AREAS) do
    local own = not LEFT_OUT[area.key] and header[area.field] and header[area.field].slots
    if own then
      local rows = rowsOf(area, own, guests and guests[area.field], 1 / m.Wild.GUEST_ODDS)
      out[area.key] = m.Hours.plan(rows, env.sides(), hour)
    end
  end
  return out
end

-- `m` has Hours, Guests and Wild; `env`: hour() ("night", "day", or nil with
-- the option off or no clock), sides() (Hours.sides), outdoors(mapId) and
-- random(n).
function HourTables.new(m, env)
  local tables = {}

  -- The plans of a map now, nil where the hour changes nothing.
  function tables.plans(mapId, header, guests)
    local hour = env.hour()
    if not (hour and header and env.outdoors(mapId)) then return nil end
    return plansOf(m, env, header, guests, hour), hour
  end

  -- The slots to roll on, by field.  `guests` are the map's, `current` the
  -- ones already chosen for this roll, both nil when there are none.
  function tables.fields(mapId, header, guests, current)
    local plans, hour = tables.plans(mapId, header, guests)
    if not (plans and next(plans)) then return current end
    local out, draw, at = {}, env.random(GRAIN) / GRAIN, env.random(GRAIN) / GRAIN
    for field, slots in pairs(current or {}) do out[field] = slots end
    for _, area in ipairs(m.Guests.AREAS) do
      local plan = plans[area.key]
      if plan and draw < plan.chance then
        local slots = out[area.field] or header[area.field].slots
        out[area.field] = m.Hours.swap(slots, area.from, area.from + #area.odds - 1, env.sides(), hour,
          m.Hours.taker(plan, at))
      end
    end
    return next(out) and out or nil
  end

  return tables
end

return HourTables
