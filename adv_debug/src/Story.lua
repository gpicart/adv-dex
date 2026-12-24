-- Story: the marks of a save's progress, one row each.  It sets the marks
-- (src/Marks.lua, src/DexMarks.lua, src/Beaten.lua) and does not play the
-- story: people stay where their own flags put them.
local MODULE = ...
local function sibling(name) return require((MODULE:gsub("Story$", name))) end
local List, Places = sibling("List"), sibling("Places")
local Marks, DexMarks, Beaten = sibling("Marks"), sibling("DexMarks"), sibling("Beaten")

local Story = {}

Story.ORDER = 40
Story.HINT = "Sets marks only: the story's people do not move"
Story.CHANGE = "A: change   B: back"

local function yes(on) return on and "Yes" or "No" end

-- A row that turns a mark on and off; `touch` copies the save first.
local function toggle(env, label, get, set)
  local on = get()
  return { label = label, value = yes(on), colour = on and "green" or nil,
    action = function()
      env.touch()
      set(not on)
    end }
end

local function page(env, title, rows, hint)
  env.menu:push(List.new({ title = title, hint = hint or Story.CHANGE, rows = rows }))
end

-- ------------------------------------------------------------ the pages

local function setBadges(env, on)
  env.touch()
  for i = 1, Marks.BADGES do env.marks:setBadge(i, on) end
end

local function badgeRows(env)
  local marks = env.marks
  local count = marks:badgeCount()
  local rows = { { label = "All of them", value = count .. " of " .. Marks.BADGES,
    action = function() setBadges(env, count < Marks.BADGES) end } }
  for i = 1, Marks.BADGES do
    rows[i + 1] = toggle(env, Places.title(marks:badgeName(i)) .. " Badge",
      function() return marks:badge(i) end, function(on) marks:setBadge(i, on) end)
  end
  return rows
end

local function ferryRow(env)
  local ready = env.marks:ferry()
  return { label = "Vermilion's ferry sails", value = yes(ready), colour = ready and "green" or nil,
    action = function(list)
      if ready then return list:say("It already does") end
      env.touch()
      env.marks:openFerry()
    end }
end

local function ticketRows(env)
  local marks, rows = env.marks, {}
  for i, ticket in ipairs(marks:tickets()) do
    rows[i] = toggle(env, ticket.label .. ", " .. ticket.place,
      function() return marks:hasTicket(ticket) end, function(on) marks:setTicket(ticket, on) end)
  end
  if marks:ferry() ~= nil then rows[#rows + 1] = ferryRow(env) end
  return rows
end

local GROUP_LABELS = { none = "None", region = "The region's", all = "All" }

local function dexRows(env, caught)
  local rows = {}
  for i, group in ipairs(DexMarks.GROUPS) do
    rows[i] = { label = GROUP_LABELS[group], value = group ~= "none" and #env.dex:species(group) or nil,
      action = function(list)
        env.touch()
        env.dex:set(caught, group)
        list:say(("Seen %d, caught %d"):format(env.dex:count(false), env.dex:count(true)))
      end }
  end
  return rows
end

local function resetRow(env)
  local all = env.beaten:all()
  return { label = "Reset every trainer", value = #all .. " beaten",
    action = function(list)
      env.touch()
      for _, id in ipairs(all) do env.beaten:set(id, false) end
      list:say(#all .. " trainers will battle again")
    end }
end

local function beatenRows(env)
  local rows, beaten = { resetRow(env) }, env.beaten
  for _, trainer in ipairs(beaten:here()) do
    rows[#rows + 1] = toggle(env, Places.title(trainer.name),
      function() return beaten:has(trainer.id) end, function(on) beaten:set(trainer.id, on) end)
  end
  return rows
end

-- ------------------------------------------------------ Story's own page

local function opens(env, label, value, title, rows, hint)
  return { label = label, value = value, action = function()
    page(env, title, function() return rows(env) end, hint)
  end }
end

local function ticketCount(marks)
  local n, list = 0, marks:tickets()
  for _, ticket in ipairs(list) do if marks:hasTicket(ticket) then n = n + 1 end end
  return n .. " of " .. #list
end

local function dexRow(env, label, caught)
  local value = env.dex:count(caught) .. " of " .. #env.dex:species("all")
  return opens(env, label, value, label, function() return dexRows(env, caught) end, "A: set   B: back")
end

local function storyRows(env)
  local marks = env.marks
  return {
    opens(env, "Badges", marks:badgeCount() .. " of " .. Marks.BADGES, "Badges", badgeRows),
    toggle(env, "League won", function() return marks:league() end, function(on) marks:setLeague(on) end),
    toggle(env, "Has the Pokedex", function() return marks:flag("FLAG_SYS_POKEDEX_GET") end,
      function(on) marks:setFlag("FLAG_SYS_POKEDEX_GET", on) end),
    toggle(env, "National Dex", function() return marks:national() end, function(on) marks:setNational(on) end),
    opens(env, "Event tickets", ticketCount(marks), "Event tickets", ticketRows),
    dexRow(env, "Seen in the Pokedex", false),
    dexRow(env, "Caught in the Pokedex", true),
    opens(env, "Trainers beaten", #env.beaten:all(), "Trainers beaten", beatenRows,
      "This map's trainers   A: change   B: back"),
  }
end

function Story.install(menu, parts, touch)
  local env = { menu = menu, touch = touch, marks = Marks.new(parts), dex = DexMarks.new(parts),
    beaten = Beaten.new(parts) }
  menu:add({ order = Story.ORDER, label = "Story",
    value = function() return env.marks:badgeCount() .. " badges" end,
    action = function() page(env, "Story", function() return storyRows(env) end, Story.HINT) end })
  return env
end

return Story
