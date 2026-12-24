-- Party: a row a Pokemon, which opens its page (src/MonPage.lua), and "Add
-- a Pokemon".
local MODULE = ...
local List = require(MODULE:gsub("Party$", "List"))
local Mon = require(MODULE:gsub("Party$", "Mon"))
local MonPage = require(MODULE:gsub("Party$", "MonPage"))
local Names = require(MODULE:gsub("Party$", "Names"))
local Pickers = require(MODULE:gsub("Party$", "Pickers"))

local Party = {}

Party.ORDER = 20

-- By SummaryData's own keys, where spd is Speed.
local STAT_NAMES = { atk = "Attack", def = "Defense", spd = "Speed", spAtk = "Sp. Atk", spDef = "Sp. Def" }

-- "+Attack -Speed", or "-" for a nature that changes nothing.
local function natureStats(SummaryData, id)
  local up, down
  for key, name in pairs(STAT_NAMES) do
    local by = SummaryData.natureStatModifier(id, key)
    if by > 1 then up = name elseif by < 1 then down = name end
  end
  return up and ("+%s -%s"):format(up, down) or "-"
end

-- What the pages read of the engine (src/MonPage.lua's `ctx`).
local function context(menu, parts, catalog)
  local Pokemon, SummaryData = parts.Pokemon, parts.SummaryData
  return {
    menu = menu, catalog = catalog, mons = Mon.new(parts),
    session = function() return parts.Runtime.getSession() end,
    party = function() return parts.Runtime.getSession().party or {} end,
    name = function(mon) return Names.title(Pokemon.displayName(mon)) end,
    nature = function(id) return Names.title(SummaryData.NATURES[id]) end,
    natureStats = function(id) return natureStats(SummaryData, id) end,
    ability = function(id) return Names.title(Pokemon.abilityName(id)) end,
    abilities = Pokemon.abilities,
    hasGenders = function(species)
      local ratio = (Pokemon.speciesMeta(species) or {}).genderRatio
      return ratio ~= Pokemon.GENDER_MALE and ratio ~= Pokemon.GENDER_FEMALE and ratio ~= Pokemon.GENDER_GENDERLESS
    end,
  }
end

local function add(ctx)
  Pickers.species(ctx.menu, ctx.catalog, "Add a Pokemon", function(id, list)
    ctx.menu:choose(list, function() return ctx.mons:add(ctx.session(), id) end,
      ("%s, level %d"):format(ctx.catalog:species(id), Mon.NEW_LEVEL))
  end)
end

local function open(ctx)
  ctx.menu:push(List.new({ title = "Party", rows = function()
    local rows = {}
    for i, mon in ipairs(ctx.party()) do
      rows[i] = { label = ctx.name(mon), value = "Lv " .. mon.level, action = function() MonPage.open(ctx, mon) end }
    end
    if #rows < Mon.PARTY then rows[#rows + 1] = { label = "Add a Pokemon", action = function() add(ctx) end } end
    return rows
  end }))
end

function Party.install(menu, parts, catalog)
  local ctx = context(menu, parts, catalog)
  menu:add({ order = Party.ORDER, label = "Party", value = function() return #ctx.party() .. " Pokemon" end,
    action = function() open(ctx) end })
  return ctx
end

return Party
