-- The switches: no wild encounters, walk through walls, trainers do not see
-- you.  They live in memory, so they are off each time the game starts.
--
-- No hook covers any of the three, so they wrap the engine's own functions:
-- a step's encounter (a roaming Pokemon's too; fishing and smashed rocks
-- are the player's own doing and stay), what the player can step on, and
-- the check of the trainers' sight.
local MODULE = ...
local List = require(MODULE:gsub("Switches$", "List"))

local Switches = {}

Switches.ORDER = 60
Switches.LIST = {
  { key = "noWild", label = "No wild encounters" },
  { key = "walls", label = "Walk through walls" },
  { key = "blind", label = "Trainers do not see you" },
}

-- Whether a step asked of the engine is the player's: it starts where the
-- player stands, and people never share a cell.
local function isPlayers(Player, step)
  return step ~= nil and step.fromX == Player.cellX and step.fromY == Player.cellY
end

-- `parts`: Collision, Encounters, Player and TrainerSight; `on`, the
-- switches by key.
function Switches.wrap(parts, on)
  local onStep, canEnter, check = parts.Encounters.onStep, parts.Collision.canEnter, parts.TrainerSight.check
  function parts.Encounters.onStep(...)
    if on.noWild then return nil end
    return onStep(...)
  end
  function parts.Collision.canEnter(game, x, y, step, ...)
    local ok, why = canEnter(game, x, y, step, ...)
    if not ok and why ~= "bounds" and on.walls and isPlayers(parts.Player, step) then return true, nil end
    return ok, why
  end
  function parts.TrainerSight.check(...)
    if on.blind then return false end
    return check(...)
  end
end

local function open(menu, on)
  menu:push(List.new({
    title = "Switches", hint = "A: on or off   B: back",
    rows = function()
      local rows = {}
      for i, switch in ipairs(Switches.LIST) do
        rows[i] = { label = switch.label, value = on[switch.key] and "On" or "Off",
          colour = on[switch.key] and "green" or nil,
          action = function() on[switch.key] = not on[switch.key] end }
      end
      return rows
    end,
  }))
end

local function summary(on)
  local n = 0
  for _, switch in ipairs(Switches.LIST) do if on[switch.key] then n = n + 1 end end
  return n == 0 and "All off" or n .. " on"
end

function Switches.install(menu, parts)
  local on = {}
  Switches.wrap(parts, on)
  menu:add({ order = Switches.ORDER, label = "Switches", value = function() return summary(on) end,
    action = function() open(menu, on) end })
  return on
end

return Switches
