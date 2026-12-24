-- The DexNav: its row in the START menu, after the Pokedex, and its two
-- screens, the map's Pokemon (AreaView.lua) and the card of one of them
-- (CardView.lua).
local DexNav = {}

DexNav.LAYER = "adv_dexnav"

function DexNav.percent(share)
  return share < 1 and "<1%" or ("%d%%"):format(math.floor(share + 0.5))
end

function DexNav.levels(row)
  return row.min == row.max and "LV " .. row.min or ("LV %d-%d"):format(row.min, row.max)
end

-- What the two screens draw.  `env` is the game as main.lua hands it.
function DexNav.view(m, env)
  local ways, Pokemon = env.ways(), env.Pokemon
  local view = { title = env.title(), icons = m["nav.Icons"], cursor = m["nav.Cursor"].new(ways),
    ways = ways, state = env.state, percent = DexNav.percent, levels = DexNav.levels, types = Pokemon.types }
  view.own, view.all = m["nav.Ways"].count(ways, function(sp) return env.state(sp) == "caught" end)
  function view.name(species) return env.state(species) == "unseen" and "?????" or Pokemon.name(species) end
  function view.meeting(species) return m["nav.Ways"].meeting(ways, species) end
  return view
end

local ARROWS = { left = { "sideways", -1 }, right = { "sideways", 1 }, up = { "vertical", -1 },
  down = { "vertical", 1 } }

-- The d-pad: the whole area, or on the card the one before and the next.
local function move(screen, input, onCard)
  for button, arrow in pairs(ARROWS) do
    if input:wasPressed(button) and not (onCard and arrow[1] == "vertical") then
      screen.view.cursor[arrow[1]](screen.view.cursor, arrow[2])
      return true
    end
  end
end

-- The screen as a layer of the engine's menus.
function DexNav.screen(m, env)
  local screen = { view = DexNav.view(m, env), card = false }
  function screen.draw()
    local view = screen.card and m["nav.CardView"] or m["nav.AreaView"]
    view.draw(env.ui, screen.view)
    love.graphics.setColor(1, 1, 1, 1)
  end
  function screen.handleInput(input)
    if input:wasPressed("b") then
      if screen.card then screen.card = false else env.close(DexNav.LAYER) end
      return env.sound()
    end
    if input:wasPressed("a") and not screen.card and screen.view.all > 0 then
      screen.card = true
      return env.sound()
    end
    if move(screen, input, screen.card) then env.sound() end
  end
  return screen
end

-- `items` with the DEXNAV row after the Pokedex's: none before the Pokedex.
function DexNav.withRow(items, open)
  for i, item in ipairs(items) do
    if item.id == "pokedex" then
      table.insert(items, i + 1, { id = "dexnav", label = "DEXNAV", onSelect = open })
      break
    end
  end
  return items
end

-- `m`, the mod's modules; `hooks`, the mod's; `enabled()`, DEXNAV's value.
function DexNav.install(m, env, hooks, enabled)
  local function open() env.open(DexNav.LAYER, DexNav.screen(m, env)) end
  hooks:wrap("ui.start_menu.items", function(next, game, items)
    items = next(game, items)
    if type(items) ~= "table" or not enabled() then return items end
    return DexNav.withRow(items, open)
  end)
end

return DexNav
