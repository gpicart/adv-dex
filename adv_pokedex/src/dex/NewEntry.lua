-- The entry that opens after catching a new Pokemon, in the middle of the
-- battle: the new Pokedex's, with its tabs.  It comes out of the dark, and B,
-- or A with no more to read, goes back to it.  In Ruby, Sapphire and Emerald
-- the Pokemon goes to the middle of the screen meanwhile, where the battle
-- takes it to ask for its nickname.
local NewEntry = {}

NewEntry.LAYER = "adv_pokedex"

local FADE = 0.3
local MIDDLE_X, MIDDLE_Y = 120, 80

-- The Pokedex to number it in: the first with it, or else the National.
-- `dexes` as env.dexes() answers them.  Answers the number.
function NewEntry.number(dexes, species, national)
  for _, dex in ipairs(dexes) do
    for number, id in pairs(dex.species) do
      if id == species then return number end
    end
  end
  return national
end

-- Where the Pokemon is, `time` (0 to 1) into its way: x, y, scale, alpha.
-- `from`: { x, y, scale }, its middle on the page, or nil when the page does
-- not show it.
function NewEntry.way(from, time)
  if not from then return MIDDLE_X, MIDDLE_Y, 1, time end
  local gone = time * time * (3 - 2 * time)
  local function to(a, b) return a + (b - a) * gone end
  return math.floor(to(from.x, MIDDLE_X) + 0.5), math.floor(to(from.y, MIDDLE_Y) + 0.5), to(from.scale, 1), 1
end

local function list(env, species, back)
  local dexes = env.dexes()
  local home = dexes[1].book
  return { species = { species }, at = 1, fresh = true, back = back, game = home and home.game,
    number = function() return NewEntry.number(dexes, species, env.Pokemon.national(species)) end }
end

-- The middle of the Pokemon on the page that is open.
local function start(env, screen)
  local view = screen.entry.view
  local at = view.skin.spot(view)
  if not at then return nil end
  return { x = at.x + 32 * at.scale, y = at.y + (32 + env.ui.ground(view.species).down) * at.scale, scale = at.scale }
end

local function drawAway(screen, time)
  local x, y, scale, alpha = NewEntry.way(screen.from, time)
  love.graphics.setColor(1, 1, 1, alpha)
  love.graphics.draw(screen.image, x, y, 0, scale, scale, 32, 32)
end

-- The screen: { draw, update }.  `caught`: { image, done(image) }, the
-- picture that goes to the middle, or none, and what follows.
function NewEntry.screen(m, env, species, caught)
  local screen = { time = 0, step = "enter", image = caught.image }
  local function leave()
    screen.step, screen.time, screen.from = "leave", 0, start(env, screen)
    screen.entry.view.away = screen.image ~= nil and screen.from ~= nil
  end
  screen.entry = m["dex.Entry"].screen(m, env, list(env, species, leave), m["dex.Skins"].of(m, env.style()))

  function screen.draw()
    screen.entry.draw()
    if screen.step == "read" then return end
    local time = math.min(1, screen.time / FADE)
    love.graphics.setColor(0, 0, 0, screen.step == "enter" and 1 - time or time)
    love.graphics.rectangle("fill", 0, 0, 240, 160)
    if screen.step == "leave" and screen.image then drawAway(screen, time) end
    love.graphics.setColor(1, 1, 1, 1)
  end
  -- In a battle the engine gives the pad to its own screens only.
  function screen.update(dt)
    if screen.step == "read" then return screen.entry.handleInput(env.input()) end
    screen.time = screen.time + dt
    if screen.time < FADE then return end
    if screen.step == "enter" then
      screen.step = "read"
    else
      env.close(NewEntry.LAYER)
      caught.done(screen.image)
    end
  end
  return screen
end

function NewEntry.open(m, env, species, caught)
  env.open(NewEntry.LAYER, NewEntry.screen(m, env, species, caught))
end

return NewEntry
