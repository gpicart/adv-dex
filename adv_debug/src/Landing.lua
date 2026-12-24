-- Where the warp puts the player on a map: the place Fly lands on, else
-- beside a door, the lowest first (a room is entered from below, and some
-- walk the player in from there), else the middle of the map's widest
-- ground.  Land first; a map that is all water is landed on surfing (the
-- engine sees to that).  Never on a person, a cell that starts a script or a
-- door, but for one with walls all round.
--
-- Pure.  A map is `ground` = { width, height, land(x, y), water(x, y),
-- taken(x, y) (door, person or script) }.
local Landing = {}

local AROUND = { { 0, 1 }, { 0, -1 }, { -1, 0 }, { 1, 0 } }

local function inside(ground, x, y)
  return x >= 0 and y >= 0 and x < ground.width and y < ground.height
end

-- The cells of `kind` one can walk to from (x, y), nearest first; `seen` is
-- shared between calls.  (x, y) itself may be anything: a door is a wall.
local function flood(ground, kind, x, y, seen)
  local cells, queue, head = {}, { { x, y } }, 1
  seen[y * ground.width + x] = true
  while queue[head] do
    local cx, cy = queue[head][1], queue[head][2]
    head = head + 1
    if ground[kind](cx, cy) then cells[#cells + 1] = { cx, cy } end
    for _, step in ipairs(AROUND) do
      local nx, ny = cx + step[1], cy + step[2]
      local key = ny * ground.width + nx
      if inside(ground, nx, ny) and not seen[key] and ground[kind](nx, ny) then
        seen[key] = true
        queue[#queue + 1] = { nx, ny }
      end
    end
  end
  return cells
end

local function firstFree(ground, cells)
  for _, cell in ipairs(cells) do
    if not ground.taken(cell[1], cell[2]) then return cell end
  end
end

local function lowestFirst(doors)
  local out = {}
  for i, door in ipairs(doors) do out[i] = { x = door.x, y = door.y, order = i } end
  table.sort(out, function(a, b)
    if a.y ~= b.y then return a.y > b.y end
    return a.order < b.order
  end)
  return out
end

-- A door with walls all round: the game stands the player on it and the
-- room's script walks them in (the League of FireRed and LeafGreen).
local function closedIn(ground, door)
  for _, step in ipairs(AROUND) do
    local x, y = door.x + step[1], door.y + step[2]
    if inside(ground, x, y) and (ground.land(x, y) or ground.water(x, y)) then return false end
  end
  return true
end

local function besideDoors(ground, kind, doors)
  for _, door in ipairs(lowestFirst(doors)) do
    if inside(ground, door.x, door.y) then
      if closedIn(ground, door) then return { door.x, door.y } end
      local cell = firstFree(ground, flood(ground, kind, door.x, door.y, {}))
      if cell then return cell end
    end
  end
end

-- The largest piece of ground there is.
local function widest(ground, kind)
  local seen, best = {}, {}
  for y = 0, ground.height - 1 do
    for x = 0, ground.width - 1 do
      if not seen[y * ground.width + x] and ground[kind](x, y) then
        local cells = flood(ground, kind, x, y, seen)
        if #cells > #best then best = cells end
      end
    end
  end
  return best
end

local function middle(ground, kind)
  local cells, cx, cy = widest(ground, kind), ground.width / 2, ground.height / 2
  local function far(cell) return math.abs(cell[1] - cx) + math.abs(cell[2] - cy) end
  local best
  for _, cell in ipairs(cells) do
    if not ground.taken(cell[1], cell[2]) and (not best or far(cell) < far(best)) then best = cell end
  end
  return best
end

-- The cell, x and y, or nil when the map has none.  `fly` is { x, y } or
-- nil; `doors` a list of { x, y }.
function Landing.find(ground, fly, doors)
  if fly and inside(ground, fly.x, fly.y) and not ground.taken(fly.x, fly.y)
    and ground.land(fly.x, fly.y) then return fly.x, fly.y end
  for _, kind in ipairs({ "land", "water" }) do
    local cell = besideDoors(ground, kind, doors) or middle(ground, kind)
    if cell then return cell[1], cell[2] end
  end
end

return Landing
