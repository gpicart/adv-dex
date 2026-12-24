-- The game's species, moves and items as rows to pick from, read when a page
-- opens: what another mod registered is there too.
--
-- `Catalog.new(parts)`: the engine's Pokemon, ItemsData, Mail, MoveLearn and
-- Types.
local MODULE = ...
local Names = require(MODULE:gsub("Catalog$", "Names"))

local Catalog = {}
Catalog.__index = Catalog

-- The last National Dex number of each region.
Catalog.REGIONS = { { "Kanto", 151 }, { "Johto", 251 }, { "Hoenn", 386 } }
Catalog.POCKETS = { { "ITEMS", "Items" }, { "POKE_BALLS", "Balls" }, { "TM_CASE", "TM/HM" },
  { "BERRY_POUCH", "Berries" }, { "KEY_ITEMS", "Key" } }
-- Past every number a mod gives a move.
Catalog.LAST_MOVE = 1023
local STRUGGLE = 165

function Catalog.new(parts) return setmetatable({ parts = parts }, Catalog) end

-- By name; the TMs before the HMs.
local function byLabel(a, b)
  local hmA, hmB = a.label:find("^HM%d") ~= nil, b.label:find("^HM%d") ~= nil
  if hmA ~= hmB then return hmB end
  if a.label ~= b.label then return a.label < b.label end
  return a.id < b.id
end

function Catalog:species(id) return Names.title(self.parts.Pokemon.name(id)) end
function Catalog:move(id) return Names.title(self.parts.Pokemon.moveName(id)) end
function Catalog:item(id)
  if not id or id == 0 then return "None" end
  return Names.title(self.parts.ItemsData.displayName(id))
end

-- { id, label, value } of region `tab`'s species, by number.
function Catalog:speciesRows(tab)
  local first = tab > 1 and Catalog.REGIONS[tab - 1][2] + 1 or 1
  local rows = {}
  for number = first, Catalog.REGIONS[tab][2] do
    local id = self.parts.Pokemon.speciesFromNational(number)
    if id then rows[#rows + 1] = { id = id, label = self:species(id), value = ("%03d"):format(number) } end
  end
  return rows
end

local function moveRow(self, id)
  local move = self.parts.Pokemon.battleMove(id)
  local power = tonumber(move.power) or 0
  local kind = Names.title(self.parts.Types.name(move.type) or "?")
  return { id = id, label = self:move(id), value = kind .. " " .. (power > 1 and power or "-") }
end

-- Every move there is but Struggle.
function Catalog:allMoves()
  local rows = {}
  for id = 1, Catalog.LAST_MOVE do
    if id ~= STRUGGLE and self.parts.Pokemon.battleMove(id) then rows[#rows + 1] = moveRow(self, id) end
  end
  table.sort(rows, byLabel)
  return rows
end

local function learnedIds(self, species)
  local Pokemon, MoveLearn, ids = self.parts.Pokemon, self.parts.MoveLearn, {}
  for _, row in ipairs(Pokemon.learnset(species)) do ids[#ids + 1] = row[2] or row.move end
  for _, id in ipairs(Pokemon.eggMoves(species) or {}) do ids[#ids + 1] = id end
  for _, item in ipairs(self:pocketItems("TM_CASE")) do
    if Pokemon.canLearnTmItem(species, item.id) then ids[#ids + 1] = Pokemon.moveFromTmItem(item.id) end
  end
  for tutor = 0, MoveLearn.tutorMoveCount() - 1 do
    if MoveLearn.canLearnTutorMove(species, tutor) then ids[#ids + 1] = MoveLearn.tutorMove(tutor) end
  end
  return ids
end

-- By level, as an Egg, by TM or HM and by tutor.
function Catalog:learnedMoves(species)
  local rows, seen = {}, {}
  for _, id in ipairs(learnedIds(self, species)) do
    if not seen[id] and self.parts.Pokemon.battleMove(id) then rows[#rows + 1] = moveRow(self, id) end
    seen[id] = true
  end
  table.sort(rows, byLabel)
  return rows
end

local function real(item) return type(item.name) == "string" and item.name:find("%a") ~= nil end

-- "Potion"; "TM01 Focus Punch".
local function itemLabel(self, id, info)
  local move = info.pocket == "TM_CASE" and self.parts.Pokemon.moveFromTmItem(id)
  return Names.title(info.name) .. (move and " " .. self:move(move) or "")
end

-- { id, label, pocket, held } of every item, TMs by number and the rest by
-- name.
function Catalog:items()
  local ItemsData, rows = self.parts.ItemsData, {}
  for id in pairs(ItemsData.ensureLoaded()) do
    local info = id ~= 0 and ItemsData.info(id)
    if info and real(info) then
      rows[#rows + 1] = { id = id, label = itemLabel(self, id, info), pocket = info.pocket,
        held = (tonumber(info.holdEffect) or 0) ~= 0 }
    end
  end
  table.sort(rows, byLabel)
  return rows
end

-- What a Pokemon can hold: with an effect, or anything but a key item, an HM
-- or Mail, which would need its letter.
function Catalog:holdable(withEffect)
  local rows = {}
  for _, row in ipairs(self:items()) do
    local allowed = row.pocket ~= "KEY_ITEMS" and not self.parts.ItemsData.isHm(row.id)
      and not self.parts.Mail.isMailItem(row.id)
    if allowed and (row.held or not withEffect) then rows[#rows + 1] = row end
  end
  return rows
end

function Catalog:pocketItems(pocket)
  local rows = {}
  for _, row in ipairs(self:items()) do if row.pocket == pocket then rows[#rows + 1] = row end end
  return rows
end

return Catalog
