-- The DexNav's brush: colours, boxes, drawings, text and Pokemon, on the
-- game's 240x160 screen.
local Paint = {}

Paint.DARK, Paint.WHITE = { 30, 34, 54 }, { 248, 248, 248 }
Paint.INK, Paint.GREY = { 40, 44, 64 }, { 120, 126, 146 }
Paint.GREEN, Paint.ORANGE, Paint.RED = { 40, 152, 96 }, { 216, 112, 16 }, { 216, 56, 48 }
Paint.LINE, Paint.EDGE, Paint.PANEL = { 208, 212, 224 }, { 200, 206, 220 }, { 234, 237, 246 }

local CLEAR = { 0, 0, 0, 0 }
local SILHOUETTE = [[
vec4 effect(vec4 color, Image image, vec2 at, vec2 screen) {
  return vec4(0.66, 0.69, 0.77, Texel(image, at).a);
}]]
-- Ruby and Sapphire's font has no button pictures.
local PLAIN = { ["{A_BUTTON}"] = "A", ["{B_BUTTON}"] = "B", ["{DPAD_LEFTRIGHT}"] = "L/R" }

local function color(rgb) love.graphics.setColor(rgb[1] / 255, rgb[2] / 255, rgb[3] / 255, 1) end

function Paint.box(rgb, x, y, w, h, round)
  color(rgb)
  love.graphics.rectangle("fill", x, y, w, h, round, round)
end

-- A box with a one pixel edge.
function Paint.frame(edge, fill, x, y, w, h)
  Paint.box(edge, x, y, w, h, 3)
  Paint.box(fill, x + 1, y + 1, w - 2, h - 2, 2)
end

-- One of Icons' drawings.
function Paint.drawing(def, x, y)
  for r, row in ipairs(def.rows) do
    for i = 1, #row do
      local ink = def.ink[row:sub(i, i)]
      if ink then Paint.box(ink, x + i - 1, y + r - 1, 1, 1) end
    end
  end
end

-- A small arrow, `step` -1 up or 1 down, 7 wide.
function Paint.arrow(x, y, step)
  for i = 0, 3 do Paint.box(Paint.RED, x + i, y + step * i, 7 - 2 * i, 1) end
end

-- The corner that marks a guest, its right end at `right`.
function Paint.corner(right, y)
  for i = 0, 4 do Paint.box(Paint.ORANGE, right - 5 + i, y + i, 5 - i, 1) end
end

-- How often it shows up, as a bar.
function Paint.share(x, y, w, share)
  Paint.box(Paint.EDGE, x, y, w, 4)
  Paint.box(Paint.GREEN, x, y, math.max(1, math.floor(w * share / 100)), 4)
end

-- The part of the brush that needs the engine: its `Font` and `Pokemon`, and
-- `plain()`, true in Ruby and Sapphire.
function Paint.new(Font, Pokemon, plain)
  local self, shader = setmetatable({}, { __index = Paint }), nil
  local function fit(text) return plain() and text:gsub("{[%u_]+}", PLAIN) or text end

  local function silhouette(on)
    shader = shader or love.graphics.newShader(SILHOUETTE)
    love.graphics.setShader(on and shader or nil)
  end

  function self.width(text, small) return Font.measure(fit(text), { small = small }) end

  function self.text(text, x, y, rgb, small, shadow)
    local up = small and plain() and 4 or 0
    local fg = { rgb[1] / 255, rgb[2] / 255, rgb[3] / 255, 1 }
    Font.draw(fit(text), x, y - up, { small = small, colors = { fg = fg, shadow = shadow or CLEAR } })
  end

  -- Small text that ends at `right`.
  function self.textTo(right, text, y, rgb) self.text(text, right - self.width(text, true), y, rgb, true) end

  function self.icon(species, x, y, unseen)
    local icon = Pokemon.icon(species)
    if not icon then return end
    silhouette(unseen)
    color(Paint.WHITE)
    love.graphics.draw(icon.image, icon.quads[0], x, y)
    silhouette(false)
  end

  -- `light` under 1 darkens it.
  function self.picture(species, x, y, unseen, light)
    local pic = Pokemon.frontPic(species, nil, false, 0x8000, "overworld")
    if not (pic and pic.image) then return end
    silhouette(unseen)
    if light then love.graphics.setColor(light, light, light, 1) else color(Paint.WHITE) end
    local quad = pic.quad or love.graphics.newQuad(0, 0, 64, 64, pic.image:getDimensions())
    love.graphics.draw(pic.image, quad, x, y)
    silhouette(false)
  end
  return self
end

return Paint
