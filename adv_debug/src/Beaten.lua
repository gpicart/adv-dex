-- The trainers already beaten: this map's, one by one, and all of them.
local Beaten = {}
Beaten.__index = Beaten

local BATTLE_OPS = { trainerbattle = true, dotrainerbattle = true }

-- `parts`: Flags, Map, Space and Trainers.
function Beaten.new(parts) return setmetatable({ parts = parts }, Beaten) end

function Beaten:has(id) return self.parts.Flags.isTrainerDefeated(self.parts.Space.getStore(), nil, id) end
function Beaten:set(id, on) self.parts.Flags.setTrainerDefeated(self.parts.Space.getStore(), nil, id, on) end

-- The trainers a person's script battles.
local function trainersIn(script, add)
  for _, row in ipairs(type(script) == "table" and script or {}) do
    if BATTLE_OPS[row.op] then add(tonumber(row.trainer or row[1])) end
  end
end

-- { { id, name } } of the people on the map the player is on, as they stand
-- in its data.
function Beaten:here()
  local bundle, out, had = self.parts.Space.ensureBundle(), {}, {}
  local events = bundle.events[self.parts.Map.current] or {}
  for _, person in ipairs(events.objects or {}) do
    trainersIn(bundle.scripts[person.scriptKey], function(id)
      local trainer = id and not had[id] and self.parts.Trainers.get(id)
      if not trainer then return end
      had[id] = true
      out[#out + 1] = { id = id, name = trainer.className .. " " .. trainer.name }
    end)
  end
  return out
end

-- Every trainer of the game that is marked, by number.
function Beaten:all()
  local out = {}
  for id in pairs(self.parts.Trainers.pack().trainers) do
    if self:has(id) then out[#out + 1] = id end
  end
  return out
end

return Beaten
