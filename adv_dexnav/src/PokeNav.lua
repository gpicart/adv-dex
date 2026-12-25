-- The DEXNAV entry of Hoenn's PokeNav, above SWITCH OFF: one step for
-- Emerald's PokeNav and one for Ruby and Sapphire's, which are different
-- screens.  The menus' labels are pictures of the game: ours is drawn once,
-- on the game's own HOENN MAP strip.
local PokeNav = {}

PokeNav.LABEL, PokeNav.HELP = "DEXNAV", "Check the wild POKéMON of this area."
-- With six entries they stand as close as in the game's six entry menu.
PokeNav.TOP, PokeNav.SPACING = 40, 16

local STRIP_W, STRIP_H, SQUARE = 128, 16, { 0.35, 0.75, 0.97 }
local WHITE, SHADE = { 1, 1, 1, 1 }, { 0.32, 0.32, 0.29, 1 }

-- The game's picture of labels with ours as one more strip at its end.
function PokeNav.labels(Font, image, textY)
  local g, w, h = love.graphics, image:getDimensions()
  local canvas = g.newCanvas(w, h + STRIP_H)
  canvas:setFilter("nearest", "nearest")
  g.push("all")
  g.reset()
  g.setCanvas(canvas)
  g.setBlendMode("replace", "premultiplied")
  g.draw(image, 0, 0)
  g.draw(image, g.newQuad(0, 0, STRIP_W, STRIP_H, w, h), 0, h)
  -- The strip's own colours, without the text.
  g.draw(image, g.newQuad(STRIP_W - 2, 0, 1, STRIP_H, w, h), 15, h, 0, STRIP_W - 15, 1)
  g.setBlendMode("alpha")
  g.setColor(SQUARE)
  g.rectangle("fill", 9, h + 5, 5, 6)
  g.setColor(1, 1, 1, 1)
  Font.draw(PokeNav.LABEL, 16, h + textY, { colors = { fg = WHITE, shadow = SHADE } })
  g.pop()
  return canvas
end

-- Answers `image()`, the labels with ours, made the first time.
local function lazyLabels(Font, original, textY)
  local from, made
  return function(entry)
    local image = original(entry)
    if image and from ~= image then from, made = image, PokeNav.labels(Font, image, textY) end
    return made
  end
end

-- ---------------------------------------------------------------- Emerald

local DEXNAV_ITEM = 14

-- `items` with ours before the last one, SWITCH OFF.
local function withItem(items, new)
  local out = {}
  for i, item in ipairs(items) do out[i] = item end
  table.insert(out, #out, new)
  return out
end

-- The three main menus (with and without MATCH CALL and RIBBONS), as the
-- option says.
local function newMenus(MainMenu)
  local lists, last = {}, {}
  for menu = 0, 2 do lists[menu], last[menu] = MainMenu.ITEMS[menu], MainMenu.LAST_CURSOR[menu] end
  return function(on)
    for menu = 0, 2 do
      MainMenu.ITEMS[menu] = on and withItem(lists[menu], DEXNAV_ITEM) or lists[menu]
      MainMenu.LAST_CURSOR[menu] = last[menu] + (on and 1 or 0)
    end
  end
end

-- `parts`: MainMenu, EmeraldGfx and Font.  `open(session)` shows the DexNav.
function PokeNav.installEmerald(parts, on, open)
  local MainMenu, Gfx = parts.MainMenu, parts.EmeraldGfx
  local setMenus, image = newMenus(MainMenu), Gfx.image
  local labels = lazyLabels(parts.Font, image, 1)
  local new, menuLabels, callback, plain = MainMenu.new, MainMenu.labels, MainMenu.callback, Gfx.plain
  local describe = MainMenu.descriptionKey

  function MainMenu.new(...)
    setMenus(on())
    return new(...)
  end
  function Gfx.image(entry)
    return entry == Gfx.manifest().sprites.options and labels(entry) or image(entry)
  end
  function MainMenu:labels()
    local menu = menuLabels(self)
    if not on() or self.menuType > 2 then return menu end
    local items = withItem(menu.items, #Gfx.manifest().labels + 1)
    local six = #items == 6
    return { items = items, yStart = six and PokeNav.TOP or menu.yStart,
      deltaY = six and PokeNav.SPACING or menu.deltaY }
  end
  function MainMenu:descriptionKey()
    return self.currMenuItem == DEXNAV_ITEM and PokeNav or describe(self)
  end
  function Gfx.plain(key, ...) return key == PokeNav and PokeNav.HELP or plain(key, ...) end
  function MainMenu:callback(input)
    local mine = self.handler == "main" and self.currMenuItem == DEXNAV_ITEM and (input.new or {}).a
    local result = callback(self, input)
    if mine and result == MainMenu.FUNC.NONE then open(false) end
    return result
  end
end

-- -------------------------------------------------------- Ruby and Sapphire

local RS_ROW, RS_OFF = 4, 5

-- The main menu's lines at the foot with ours; the game's notices after them
-- keep their numbers.
local function rsHelp(state, help)
  return setmetatable({}, { __index = function(_, i)
    if state.helpOverride or i < RS_ROW + 1 then return help[i] end
    return i == RS_ROW + 1 and PokeNav.HELP or help[i - 1]
  end })
end

-- The strips in the order of the rows: ours is the last of the picture.
local function rsLabels(Gfx, labels, options)
  local draw = Gfx.draw
  function Gfx.draw(entry, x, y, w, h, qx, qy, ...)
    if entry ~= options.mine then return draw(entry, x, y, w, h, qx, qy, ...) end
    local row = qy / STRIP_H
    row = row == RS_ROW and RS_OFF or row == RS_OFF and RS_ROW or row
    return draw(entry, x, y, w, h, qx, row * STRIP_H, ...)
  end
  local image = Gfx.image
  function Gfx.image(entry) return entry == options.mine and labels(options.game) or image(entry) end
end

local function rsMenu(state, options)
  local nav, main = state.nav, state.nav.menus.main
  options.game, options.mine = nav.sprites.options_main, { w = STRIP_W, h = STRIP_H }
  state.nav = setmetatable({
    menus = setmetatable({ main = { optionX = main.optionX, top = PokeNav.TOP, spacing = PokeNav.SPACING, count = 6,
      help = rsHelp(state, main.help) } }, { __index = nav.menus }),
    sprites = setmetatable({ options_main = options.mine }, { __index = nav.sprites }),
  }, { __index = nav })
  local setMenu, input = state.setMenu, state.menuInput
  function state.setMenu(self, menu, cursor)
    setMenu(self, menu, cursor)
    if menu == "main" then self.rows[RS_OFF + 1] = true end
  end
  function state.menuInput(self, pressed)
    local rows = self.menu == "main" and (pressed.new or {}).a and not self.helpOverride
    if rows and self.cursor == RS_ROW then return options.open() end
    if rows and self.cursor == RS_OFF then return self:shutdown() end
    return input(self, pressed)
  end
  state:setMenu("main")
end

-- `parts`: RubyNav, RubyGfx and Font.
function PokeNav.installRuby(parts, on, open)
  local options = { open = open }
  rsLabels(parts.RubyGfx, lazyLabels(parts.Font, parts.RubyGfx.image, 0), options)
  local show = parts.RubyNav.show
  function parts.RubyNav.show(...)
    local state = show(...)
    if on() then rsMenu(state, options) end
    return state
  end
end

return PokeNav
