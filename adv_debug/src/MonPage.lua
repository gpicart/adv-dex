-- A Pokemon's page: every row changes one thing of it and leaves the rest
-- as it was (src/Mon.lua).
local MODULE = ...
local List = require(MODULE:gsub("MonPage$", "List"))
local Number = require(MODULE:gsub("MonPage$", "Number"))
local Mon = require(MODULE:gsub("MonPage$", "Mon"))
local Pickers = require(MODULE:gsub("MonPage$", "Pickers"))

local MonPage = {}

MonPage.HINT = "A: change   B: back"
MonPage.NATURES = 25

-- `ctx`: menu, mons (a Mon), catalog, nature(id), ability(id), party().

local function numberRow(ctx, opts)
  return { label = opts.label, value = tostring(opts.value), action = function(list)
    ctx.menu:push(Number.new({ title = opts.title, label = opts.label, value = opts.value, min = opts.min or 0,
      max = opts.max, big = opts.big,
      onSet = function(value)
        ctx.menu:edit(list, function() return opts.set(value) end, opts.label .. " " .. value)
      end }))
  end }
end

local function speciesRow(ctx, mon)
  return { label = "Species", value = ctx.catalog:species(mon.species), action = function()
    Pickers.species(ctx.menu, ctx.catalog, "Species", function(id, list)
      ctx.menu:choose(list, function() return ctx.mons:setSpecies(mon, id) end, "Species and moves changed")
    end)
  end }
end

local function moveRows(ctx, mon, rows)
  for slot = 1, math.min(Mon.MOVES, #mon.moves + 1) do
    local id, title = mon.moves[slot], "Move " .. slot
    rows[#rows + 1] = { label = title, value = id and ctx.catalog:move(id) or "None", action = function()
      Pickers.move(ctx.menu, ctx.catalog, mon.species, title, id ~= nil, function(picked, list)
        ctx.menu:choose(list, function() return ctx.mons:setMove(mon, slot, picked) end, "Moves changed")
      end)
    end }
  end
  rows[#rows + 1] = { label = "Moves of its level", action = function(list)
    ctx.menu:edit(list, function() return ctx.mons:levelMoves(mon) end, "Moves of level " .. mon.level)
  end }
end

local function itemRow(ctx, mon)
  return { label = "Held item", value = ctx.catalog:item(mon.item or mon.heldItem), action = function()
    Pickers.held(ctx.menu, ctx.catalog, "Held item", function(id, list)
      ctx.menu:choose(list, function() return Mon.setItem(mon, id) end, "Holds " .. ctx.catalog:item(id))
    end)
  end }
end

local function natureRow(ctx, mon, traits)
  return { label = "Nature", value = ctx.nature(traits.nature), action = function()
    ctx.menu:push(List.new({ title = "Nature", hint = "A: pick   B: back", index = traits.nature + 1,
      rows = function()
        local rows = {}
        for id = 0, MonPage.NATURES - 1 do
          rows[id + 1] = { label = ctx.nature(id), value = ctx.natureStats(id), action = function(list)
            ctx.menu:choose(list, function() return ctx.mons:wish(mon, { nature = id }) end,
              "Nature " .. ctx.nature(id))
          end }
        end
        return rows
      end }))
  end }
end

-- A row that goes between two values, nil when the species has only one.
local function flipRow(ctx, mon, label, value, wish)
  return { label = label, value = value, action = wish and function(list)
    ctx.menu:edit(list, function() return ctx.mons:wish(mon, wish) end, label .. " changed")
  end }
end

local function personalityRows(ctx, mon, rows)
  local traits, pair = ctx.mons:traits(mon), ctx.abilities(mon.species)
  rows[#rows + 1] = natureRow(ctx, mon, traits)
  local two = pair[2] ~= 0 and pair[2] ~= pair[1]
  rows[#rows + 1] = flipRow(ctx, mon, "Ability", ctx.ability(mon.ability), two and { slot = 1 - traits.slot } or nil)
  local genders = { M = { "Male", "F" }, F = { "Female", "M" }, U = { "None" } }
  local gender = genders[traits.gender] or genders.U
  rows[#rows + 1] = flipRow(ctx, mon, "Gender", gender[1],
    ctx.hasGenders(mon.species) and { gender = gender[2] } or nil)
  local shiny = flipRow(ctx, mon, "Shiny", traits.shiny and "On" or "Off", { shiny = not traits.shiny })
  shiny.colour = traits.shiny and "green" or nil
  rows[#rows + 1] = shiny
end

-- The six IVs or EVs.  opts: field, title, roomFor(key), set(key, value),
-- presets.
local function statPage(ctx, mon, opts)
  ctx.menu:push(List.new({ title = opts.title, hint = MonPage.HINT, rows = function()
    local rows = {}
    for i, stat in ipairs(Mon.STATS) do
      rows[i] = numberRow(ctx, { title = opts.title, label = stat[2], value = (mon[opts.field] or {})[stat[1]] or 0,
        max = opts.roomFor(stat[1]), set = function(value) return opts.set(stat[1], value) end })
    end
    for _, preset in ipairs(opts.presets) do
      rows[#rows + 1] = { label = "All " .. preset, action = function(list)
        ctx.menu:edit(list, function() return ctx.mons:setAll(mon, opts.field, preset) end, "All " .. preset)
      end }
    end
    return rows
  end }))
end

local function spread(values)
  local out = {}
  for i, stat in ipairs(Mon.STATS) do out[i] = (values or {})[stat[1]] or 0 end
  return table.concat(out, "/")
end

local function statRows(ctx, mon, rows)
  rows[#rows + 1] = { label = "IVs", value = spread(mon.ivs), action = function()
    statPage(ctx, mon, { field = "ivs", title = "IVs", presets = { 31, 0 },
      roomFor = function() return Mon.MAX_IV end,
      set = function(key, value) return ctx.mons:setIv(mon, key, value) end })
  end }
  rows[#rows + 1] = { label = "EVs", value = spread(mon.evs), action = function()
    statPage(ctx, mon, { field = "evs", title = "EVs (510 in all)", presets = { 85, 0 },
      roomFor = function(key) return ctx.mons:evRoom(mon, key) end,
      set = function(key, value) return ctx.mons:setEv(mon, key, value) end })
  end }
end

local function partyRows(ctx, mon, rows)
  rows[#rows + 1] = { label = "Move to first", action = function(list)
    ctx.menu:edit(list, function() return Mon.first(ctx.party(), mon) end, "First in the party")
  end }
  rows[#rows + 1] = { label = "Remove from the party", action = function(list)
    ctx.menu:choose(list, function() return Mon.remove(ctx.party(), mon) end, "Removed")
  end }
end

local function rowsOf(ctx, mon)
  local rows = { speciesRow(ctx, mon), numberRow(ctx, { title = "Level", label = "Level", value = mon.level, min = 1,
    max = 100, set = function(value) return ctx.mons:setLevel(mon, value) end }) }
  moveRows(ctx, mon, rows)
  rows[#rows + 1] = itemRow(ctx, mon)
  personalityRows(ctx, mon, rows)
  statRows(ctx, mon, rows)
  rows[#rows + 1] = numberRow(ctx, { title = "Friendship", label = "Friendship", value = mon.friendship or 0,
    max = 255, big = 50, set = function(value) return ctx.mons:setFriendship(mon, value) end })
  partyRows(ctx, mon, rows)
  return rows
end

function MonPage.open(ctx, mon)
  ctx.menu:push(List.new({ title = ctx.name(mon), hint = MonPage.HINT, rows = function() return rowsOf(ctx, mon) end }))
end

return MonPage
