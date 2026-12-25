-- Strength's boulders: how to push one from its place to a switch or a hole.
local Boulders = { PATIENCE = 300000 }
local DELTA = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
local ORDER = { "up", "down", "left", "right" }

local function key(state) return table.concat({ state.bx, state.by, state.x, state.y }, ",") end

-- One step of the player; nil when it cannot be, `pushed` when it moves the
-- boulder.  `free(x, y, tx, ty, dir)` is the floor without the boulder.
local function step(state, dir, free)
  local dx, dy = DELTA[dir][1], DELTA[dir][2]
  local x, y = state.x + dx, state.y + dy
  if not free(state.x, state.y, x, y, dir) then return nil end
  if x ~= state.bx or y ~= state.by then return { bx = state.bx, by = state.by, x = x, y = y } end
  if not free(x, y, x + dx, y + dy, dir) then return nil end
  -- The player stays put while the boulder rolls.
  return { bx = x + dx, by = y + dy, x = state.x, y = state.y, pushed = dir }
end

local function pushes(state)
  local out = {}
  while state do
    if state.pushed then table.insert(out, 1, { dir = state.pushed, x = state.x, y = state.y }) end
    state = state.before
  end
  return out
end

-- The pushes in order, each { dir, x, y } with where to stand; nil when the
-- boulder cannot get to `goal`.
function Boulders.solve(boulder, player, goal, free)
  local first = { bx = boulder[1], by = boulder[2], x = player[1], y = player[2] }
  local queue, seen = { first }, { [key(first)] = true }
  local head = 1
  while queue[head] do
    local state = queue[head]
    head = head + 1
    if state.bx == goal[1] and state.by == goal[2] then return pushes(state) end
    for _, dir in ipairs(ORDER) do
      local after = step(state, dir, free)
      if after and not seen[key(after)] then
        after.before, seen[key(after)] = state, true
        queue[#queue + 1] = after
      end
    end
  end
end

-- Where the player can walk with the boulders where they are, and a name for
-- it: the boulders and the first cell of that ground.
local function ground(state, free)
  local reached, queue, head = { [state.x .. "," .. state.y] = true }, { { state.x, state.y } }, 1
  local first = state.x .. "," .. state.y
  while queue[head] do
    local x, y = queue[head][1], queue[head][2]
    head = head + 1
    for _, dir in ipairs(ORDER) do
      local tx, ty = x + DELTA[dir][1], y + DELTA[dir][2]
      local cell = tx .. "," .. ty
      if not reached[cell] and not state.at[cell] and free(x, y, tx, ty, dir) then
        reached[cell], queue[#queue + 1] = true, { tx, ty }
        if cell < first then first = cell end
      end
    end
  end
  local names = {}
  for cell in pairs(state.at) do names[#names + 1] = cell end
  table.sort(names)
  return queue, first .. "|" .. table.concat(names, ";"), reached
end

-- The boulder next to x, y in that direction, pushed; nil when it cannot be.
local function pushed(state, x, y, dir, free)
  local dx, dy = DELTA[dir][1], DELTA[dir][2]
  local bx, by = x + dx, y + dy
  local from, to = bx .. "," .. by, (bx + dx) .. "," .. (by + dy)
  if not state.at[from] or state.at[to] then return nil end
  if not free(x, y, bx, by, dir) or not free(bx, by, bx + dx, by + dy, dir) then return nil end
  local at = { [to] = true }
  for cell in pairs(state.at) do if cell ~= from then at[cell] = true end end
  return { x = x, y = y, at = at, pushed = dir, before = state }
end

-- Pushes that open a way for the player to `goal` through many boulders;
-- `boulders` is a list of cells.  As in solve, but whole walks are one step.
function Boulders.open(boulders, player, goal, free)
  local first = { x = player[1], y = player[2], at = {} }
  for _, cell in ipairs(boulders) do first.at[cell[1] .. "," .. cell[2]] = true end
  local queue, seen, head = { first }, {}, 1
  while queue[head] and head < Boulders.PATIENCE do
    local state = queue[head]
    head = head + 1
    local cells, name, reached = ground(state, free)
    if reached[goal[1] .. "," .. goal[2]] then return pushes(state) end
    for _, cell in ipairs(seen[name] and {} or cells) do
      for _, dir in ipairs(ORDER) do queue[#queue + 1] = pushed(state, cell[1], cell[2], dir, free) end
    end
    seen[name] = true
  end
end

return Boulders
