-- The DexNav: its row in the START menu, after the Pokedex and until the
-- PokeNav takes it in (PokeNav.lua), and its two screens, the map's Pokemon (AreaView.lua) and the card of one of them
-- (CardView.lua), from where A calls it (Call.lua).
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
  view.onSelect, view.hour = env.select.get, env.hour()
  view.calls, view.chain, view.marks = env.calls, env.chain, m["nav.Chain"].MARKS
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

-- Why the Pokemon on the card cannot be called, in words; nil when it can.
local function readRefusal(m, env, view)
  local Call, way = m["nav.Call"], view.cursor:at()
  view.refusal = env.calls() and Call.REFUSALS[Call.refusal(way.key, env.around())] or nil
end

-- A on the card: the battle, when calls are on and nothing stands in the way.
local function call(m, env, view)
  if not env.calls() then return end
  if view.refusal then return env.sound("SE_FAILURE") end
  local _, row = view.cursor:at()
  env.sound("SE_SELECT")
  env.fight(DexNav.LAYER, m["nav.Call"].encounter(row, env.random))
end

-- The screen as a layer of the engine's menus.  `held`: SELECT opened it, and
-- that press is not one of its own.
function DexNav.screen(m, env, held)
  local screen = { view = DexNav.view(m, env), card = false }
  function screen.draw()
    local view = screen.card and m["nav.CardView"] or m["nav.AreaView"]
    view.draw(env.ui, screen.view)
    love.graphics.setColor(1, 1, 1, 1)
  end
  local function openCard()
    screen.card = true
    readRefusal(m, env, screen.view)
  end
  local function back()
    if screen.card then screen.card = false else env.close(DexNav.LAYER) end
  end
  function screen.handleInput(input)
    local select = input:wasPressed("select")
    if select and held then return end
    held = false
    if input:wasPressed("a") and screen.card then return call(m, env, screen.view) end
    if select then
      env.select.toggle()
    elseif input:wasPressed("b") then
      back()
    elseif input:wasPressed("a") and screen.view.all > 0 then
      openCard()
    elseif move(screen, input, screen.card) then
      if screen.card then openCard() end
    else
      return
    end
    env.sound("SE_SELECT")
  end
  return screen
end

-- `items` with the DEXNAV row after the Pokedex's: none before the Pokedex,
-- nor once Hoenn's PokeNav has it.
function DexNav.withRow(items, open)
  for _, item in ipairs(items) do
    if item.id == "pokenav" then return items end
  end
  for i, item in ipairs(items) do
    if item.id == "pokedex" then
      table.insert(items, i + 1, { id = "dexnav", label = "DEXNAV", onSelect = function() open() end })
      break
    end
  end
  return items
end

-- `m`, the mod's modules; `hooks`, the mod's; `enabled()`, DEXNAV's value.
-- Answers what opens it, `held` when SELECT does.
function DexNav.install(m, env, hooks, enabled)
  local function open(held) env.open(DexNav.LAYER, DexNav.screen(m, env, held)) end
  hooks:wrap("ui.start_menu.items", function(next, game, items)
    items = next(game, items)
    if type(items) ~= "table" or not enabled() then return items end
    return DexNav.withRow(items, open)
  end)
  return open
end

return DexNav
