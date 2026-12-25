-- The closed Pokedex's list: which Pokemon are on the cover, in what order,
-- under which filters, and where the cursor is.  Pure Lua.
local Roster = {}
Roster.__index = Roster

-- The filters' rows, in the panel's order.  Each one's values are told by
-- `values(roster)`; the first is no filter.
local SHOW = { "ALL", "SEEN", "CAUGHT", "MISSING" }
local LETTERS = { "ANY" }
for code = 65, 90 do LETTERS[#LETTERS + 1] = string.char(code) end
Roster.FILTERS = {
  { key = "dex", label = "POKEDEX" }, { key = "show", label = "SHOW" }, { key = "type", label = "TYPE" },
  { key = "letter", label = "LETTER" },
}

-- env = { dexes = { { name, species = { ... } } ... }, state(species),
--         types(species), name(species), typeNames = { { id, name } ... },
--         columns, rows: how many are on the screen }
function Roster.new(env)
  local self = setmetatable({ env = env, at = 1, top = 0, columns = env.columns, rows = env.rows }, Roster)
  self.values = { dex = {}, show = SHOW, type = { "ANY" }, letter = LETTERS }
  for i, dex in ipairs(env.dexes) do self.values.dex[i] = dex.name end
  for i, def in ipairs(env.typeNames) do self.values.type[i + 1] = def[2] end
  self.pick = { dex = 1, show = 1, type = 1, letter = 1 }
  self:refresh()
  return self
end

local function shown(show, state)
  if show == "SEEN" then return state ~= "unseen" end
  if show == "CAUGHT" then return state == "caught" end
  if show == "MISSING" then return state ~= "caught" end
  return true
end

-- An unseen Pokemon's type and name are not told, so those filters leave it
-- out.
function Roster:fits(species)
  local env, pick, state = self.env, self.pick, self.env.state(species)
  if not shown(SHOW[pick.show], state) then return false end
  if pick.type == 1 and pick.letter == 1 then return true end
  if state == "unseen" then return false end
  local pair, id = env.types(species), pick.type > 1 and env.typeNames[pick.type - 1][1]
  if id and pair[1] ~= id and pair[2] ~= id then return false end
  return pick.letter == 1 or env.name(species):sub(1, 1) == LETTERS[pick.letter]
end

-- The list again, the cursor on the same Pokemon when it is still there.
function Roster:refresh()
  local kept = self:species()
  self.list, self.numbers, self.caught = {}, {}, 0
  for number, species in ipairs(self.env.dexes[self.pick.dex].species) do
    if self.env.state(species) == "caught" then self.caught = self.caught + 1 end
    if self:fits(species) then
      self.list[#self.list + 1], self.numbers[species] = species, number
    end
  end
  self:go(1)
  if kept then self:find(kept) end
end

function Roster:species() return self.list and self.list[self.at] end
function Roster:number(species) return self.numbers[species] end
function Roster:filtered()
  return self.pick.show > 1 or self.pick.type > 1 or self.pick.letter > 1
end

-- The cursor on place `at`, its line on the screen.
function Roster:go(at)
  self.at = math.max(1, math.min(at, #self.list))
  local line = math.floor((self.at - 1) / self.columns)
  self.top = math.max(line - self.rows + 1, math.min(self.top, line))
  self.top = math.max(0, math.min(self.top, self:lines() - self.rows))
end

function Roster:lines() return math.ceil(#self.list / self.columns) end

function Roster:find(species)
  for i, id in ipairs(self.list) do
    if id == species then
      self:go(i)
      return true
    end
  end
  return false
end

-- The d-pad; false when there is nowhere to go.
function Roster:move(step)
  local before = self.at
  local to = before + step
  if math.abs(step) > 1 then
    -- A last line shorter than the column still gets the cursor.
    local line = math.floor((before - 1) / self.columns)
    if to < 1 or (to > #self.list and line == self:lines() - 1) then return false end
  end
  self:go(to)
  return self.at ~= before
end

-- LEFT and RIGHT on a filter's row: its values go round.
function Roster:turn(key, step)
  local count = #self.values[key]
  self.pick[key] = (self.pick[key] - 1 + step) % count + 1
  self:refresh()
  return count > 1
end

function Roster:clear()
  self.pick.show, self.pick.type, self.pick.letter = 1, 1, 1
  self:refresh()
end

function Roster:label(key) return self.values[key][self.pick[key]] end

-- Those on the list that have an entry to open, and the place of the one
-- under the cursor.
function Roster:known()
  local out, at = {}, nil
  for i, species in ipairs(self.list) do
    if self.env.state(species) ~= "unseen" then
      out[#out + 1] = species
      if i == self.at then at = #out end
    end
  end
  return out, at
end

return Roster
