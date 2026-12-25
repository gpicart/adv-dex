-- Strength's boulders: how to push one from its place to a switch or a hole.
local Boulders = {}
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

return Boulders
