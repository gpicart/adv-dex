-- The page of "A Tale Across the Sea": Kanto, Hoenn and Johto in one game.  It takes
-- the player across as the boat does, or to any map of a region, and shows
-- and changes what was won in each.  Without that mod it has no row.
local MODULE = ...
local function sibling(name) return require((MODULE:gsub("SeaPage$", name))) end
local List, Names, Warp = sibling("List"), sibling("Names"), sibling("Warp")

local SeaPage = {}

SeaPage.ORDER = 74
SeaPage.LABEL = "A Tale Across the Sea"

local WON = "FLAG_SYS_GAME_CLEAR"
local BADGES = {
  hoenn = { "Stone", "Knuckle", "Dynamo", "Heat", "Balance", "Feather", "Mind", "Rain" },
  kanto = { "Boulder", "Cascade", "Thunder", "Rainbow", "Soul", "Marsh", "Volcano", "Earth" },
  johto = { "Zephyr", "Hive", "Plain", "Fog", "Storm", "Mineral", "Glacier", "Rising" },
}
SeaPage.BADGES = BADGES

local function yes(on) return on and "Yes" or "No" end
local function nameOf(region) return Names.title(region.name) end

local function pipsOf(region)
  local out = {}
  for i = 1, #BADGES[region.id] do out[i] = region.hasBadge(i) end
  return out
end

-- ------------------------------------------------------------ the badges

local function setAll(env, region, on)
  env.world.touch()
  for i = 1, #BADGES[region.id] do region.setBadge(i, on) end
end

local function badgeRows(env, region)
  local count, names = region.badges(), BADGES[region.id]
  local rows = { { label = "All of them", value = count .. " of " .. #names,
    action = function() setAll(env, region, count < #names) end } }
  for i, name in ipairs(names) do
    local on = region.hasBadge(i)
    rows[i + 1] = { label = name .. " Badge", value = yes(on), colour = on and "green" or nil,
      action = function()
        env.world.touch()
        region.setBadge(i, not on)
      end }
  end
  return rows
end

local function openBadges(env, region)
  env.menu:push(List.new({
    title = nameOf(region) .. "'s badges", hint = "A: change   B: back",
    rows = function() return badgeRows(env, region) end,
  }))
end

-- ------------------------------------------------------------ the regions

-- As the boat does: a region not begun gets its story ready.
local function sail(env, region)
  env.world.touch()
  env.menu:leave()
  env.sea().tests.land(region.id)
end

local function sailRow(env, region, here)
  return { label = "Sail to " .. nameOf(region), value = here and "You are here" or nil,
    colour = here and "gold" or nil, rule = not here, action = function() sail(env, region) end }
end

local function leagueRow(env, region)
  local won = region.league()
  return { label = nameOf(region) .. "'s League won", value = yes(won), colour = won and "green" or nil,
    action = function()
      env.world.touch()
      env.parts.Flags.setFlag(env.parts.Space.getStore(), nil, region.flag(WON), not won)
      -- What Emerald's own menus read.
      if region.id == "hoenn" then env.parts.Runtime.getSession().game_cleared = not won end
    end }
end

-- One region's rows, together.
local function addRegion(env, rows, region, here)
  rows[#rows + 1] = sailRow(env, region, here)
  rows[#rows + 1] = { label = "Warp in " .. nameOf(region),
    action = function() Warp.open(env.menu, env.world, region) end }
  rows[#rows + 1] = { label = nameOf(region) .. "'s badges", pips = pipsOf(region),
    action = function() openBadges(env, region) end }
  -- Johto has no League of its own yet.
  if region.league then rows[#rows + 1] = leagueRow(env, region) end
end

function SeaPage.rows(env)
  local rows = {}
  for i, region in ipairs(env.world.places()) do addRegion(env, rows, region, i == 1) end
  return rows
end

-- `world`: src/World.lua's; `sea()`: that mod's exports, or nil.
function SeaPage.install(menu, parts, world, sea)
  local env = { menu = menu, parts = parts, world = world, sea = sea }
  menu:add({ order = SeaPage.ORDER, label = SeaPage.LABEL,
    shown = function() return sea() ~= nil and world.regions.joined() end,
    value = function() return nameOf(world.places()[1]) end,
    action = function()
      menu:push(List.new({ title = SeaPage.LABEL, rows = function() return SeaPage.rows(env) end }))
    end })
end

return SeaPage
