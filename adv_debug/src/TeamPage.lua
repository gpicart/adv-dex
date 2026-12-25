-- A trainer's battle without fighting it: the team (src/Team.lua), a page
-- for each Pokemon, the fight and the copy to the party.
local MODULE = ...
local List = require(MODULE:gsub("TeamPage$", "List"))
local Team = require(MODULE:gsub("TeamPage$", "Team"))

local TeamPage = {}

TeamPage.UNKNOWN = "Drawn in battle"

local function monRows(info)
  local rows = {
    { label = "Level", value = tostring(info.level) },
    { label = "Held item", value = info.item or "None" },
    { label = "Ability", value = info.ability or TeamPage.UNKNOWN },
    { label = "Nature", value = info.nature or TeamPage.UNKNOWN },
    { label = "IVs", value = info.ivs },
    { label = "EVs", value = info.evs },
  }
  for i, move in ipairs(info.moves) do rows[#rows + 1] = { label = "Move " .. i, value = move } end
  return rows
end

local function openMon(menu, info)
  menu:push(List.new({ title = info.name, hint = "B: back   IVs, EVs: HP Atk Def SpA SpD Spe",
    rows = function() return monRows(info) end }))
end

local function copyRow(ctx, team)
  return { label = "Copy to my party", value = "Replaces it", action = function(list)
    ctx.menu:edit(list, function() Team.copy(ctx.parts, ctx.parts.Runtime.getSession(), team) end,
      "The party is this team now")
  end }
end

-- ctx = { menu, parts, fight, build }; build(id), if there, answers the team.
function TeamPage.open(ctx, title, id)
  local team = ctx.build and ctx.build(id) or Team.build(ctx.parts, id)
  ctx.menu:push(List.new({ title = title, rows = function()
    local rows = {}
    for i, mon in ipairs(team) do
      local info = Team.describe(ctx.parts, mon)
      rows[i] = { label = info.name, value = ("Lv %d%s"):format(info.level, info.item and ", " .. info.item or ""),
        action = function() openMon(ctx.menu, info) end }
    end
    rows[#rows + 1] = { label = "Fight", colour = "green", value = "Start the battle",
      action = function() ctx.fight:trainer(id) end }
    rows[#rows + 1] = copyRow(ctx, team)
    return rows
  end }))
end

return TeamPage
