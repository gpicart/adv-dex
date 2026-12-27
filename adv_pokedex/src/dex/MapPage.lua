-- The WHERE tab as a map, on every model: the page of the region with the
-- places of the Pokemon lit, the one in hand marked, and under it what there
-- is to know of that one.  A model says where it goes (Skins.lua's `map`):
--
--   { x, y, w, h, foot = { x, y, right } }
--
-- With several regions, their names are in a bar at the map's foot.
local MapPage = {}

local WHITE, INK, YELLOW = { 255, 255, 255 }, { 16, 18, 34 }, { 255, 224, 72 }
local LIT = { water = { 40, 112, 248 }, land = { 240, 64, 56 }, special = { 248, 168, 40 } }
local NIGHT = { 10, 14, 40 }
-- How dark the map is with places on it, and with none.
local DIM, EMPTY = 0.22, 0.55
-- Room out of the map for the mark of a place at its edge.
local PAST = 3
local BLINK = 0.5
-- The bar of the regions, and the names of the ones without the Pokemon.
local BAR, GREY = 14, { 124, 130, 158 }
local SIDES = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }

local function tint(rgb, alpha, x, y, w, h)
  love.graphics.setColor(rgb[1] / 255, rgb[2] / 255, rgb[3] / 255, alpha)
  love.graphics.rectangle("fill", x, y, w, h)
end

-- How far the map goes so that `place` is in the middle of the box, or the
-- whole map when it fits.
function MapPage.scroll(box, place, atlas)
  local x, y, count = 0, 0, place and #place.squares or 0
  for _, square in ipairs(place and place.squares or {}) do x, y = x + square.x + 0.5, y + square.y + 0.5 end
  local function by(sum, whole, size)
    local middle = count > 0 and sum / count * atlas.SQUARE or whole / 2
    if size >= whole then return math.floor((whole - size) / 2) end
    return math.max(-PAST, math.min(whole + PAST - size, math.floor(middle - size / 2)))
  end
  return by(x, atlas.WIDTH, box.w), by(y, atlas.HEIGHT, box.h)
end

-- A line `thick` wide around squares, `gap` pixels out of them.
local function outline(ui, squares, x0, y0, rgb, gap, thick)
  local has = {}
  for _, one in ipairs(squares) do has[one.y * 64 + one.x] = true end
  for _, one in ipairs(squares) do
    local x, y = x0 + one.x * 8, y0 + one.y * 8
    local function out(dx, dy) return has[(one.y + dy) * 64 + one.x + dx] and 0 or gap end
    for _, side in ipairs(SIDES) do
      local dx, dy = side[1], side[2]
      if not has[(one.y + dy) * 64 + one.x + dx] then
        if dx ~= 0 then
          ui.box(rgb, dx < 0 and x - gap or x + 8 + gap - thick, y - out(0, -1), thick, 8 + out(0, -1) + out(0, 1))
        else
          ui.box(rgb, x - out(-1, 0), dy < 0 and y - gap or y + 8 + gap - thick, 8 + out(-1, 0) + out(1, 0), thick)
        end
      end
    end
  end
end

-- What is inside another place: a dot over it.
local function dot(ui, rgb, x, y)
  ui.box(INK, x - 1, y - 1, 10, 10, 3)
  ui.box(WHITE, x, y, 8, 8, 2)
  ui.box(rgb, x + 1, y + 1, 6, 6, 2)
end

-- All but the one in hand: the ones with the same colour are one shape.
local function light(ui, view, places, hand, x0, y0)
  local shapes, lit = { water = {}, land = {}, special = {} }, {}
  for _, place in ipairs(places) do
    for _, square in ipairs(place ~= hand and place.squares or {}) do
      if not square.inside then
        local shape, key = shapes[place.kind], ("%s %d %d"):format(place.kind, square.x, square.y)
        if not lit[key] then
          lit[key], shape[#shape + 1] = true, square
          tint(LIT[place.kind], 0.62, x0 + square.x * 8, y0 + square.y * 8, 8, 8)
        end
      end
    end
  end
  for kind, shape in pairs(shapes) do outline(ui, shape, x0, y0, view.device.mix(LIT[kind], WHITE, 0.6), 0, 1) end
  for i = #places, 1, -1 do
    local place = places[i]
    for _, square in ipairs(place ~= hand and place.squares or {}) do
      if square.inside then dot(ui, LIT[place.kind], x0 + square.x * 8, y0 + square.y * 8) end
    end
  end
end

local function mark(ui, place, x0, y0, isOn)
  outline(ui, place.squares, x0, y0, INK, 3, 1)
  outline(ui, place.squares, x0, y0, WHITE, 2, 2)
  for _, square in ipairs(place.squares) do
    local x, y = x0 + square.x * 8, y0 + square.y * 8
    if square.inside then
      ui.box(LIT[place.kind], x, y, 8, 8)
      if isOn then ui.box(YELLOW, x + 1, y + 1, 6, 6, 2) end
    else
      tint(isOn and YELLOW or LIT[place.kind], 0.6, x, y, 8, 8)
    end
  end
end

local function label(ui, view, text, middle, y)
  local w = ui.width(text, true) + 10
  ui.box(INK, middle - math.floor(w / 2), y, w, 13, 3)
  view.device.middle(ui, text, middle, y, WHITE)
end

-- The map goes on a little out of its edges, whose own line is left out.
local EDGE = 2
local function drawPicture(atlas, page, x, y)
  local picture, wide, tall = atlas.picture(page), atlas.WIDTH - 2 * EDGE, atlas.HEIGHT - 2 * EDGE
  local inner, more = love.graphics.newQuad(EDGE, EDGE, wide, tall, picture:getDimensions()), 2 * (PAST + EDGE)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(picture, inner, x - PAST, y - PAST, 0, (wide + more) / wide, (tall + more) / tall)
  love.graphics.draw(picture, inner, x + EDGE, y + EDGE)
end

local function drawMap(ui, view, box, spots)
  local atlas, hand = view.atlas, spots:place()
  local page, places = spots:open()
  local dx, dy = MapPage.scroll(box, hand, atlas)
  local x0, y0, empty = box.x - dx, box.y - dy, spots:empty()
  view.within(box.x, box.y, box.w, box.h, function()
    drawPicture(atlas, page, x0, y0)
    tint(NIGHT, empty and EMPTY or DIM, box.x, box.y, box.w, box.h)
    light(ui, view, places, hand, x0, y0)
    if hand and hand.page then mark(ui, hand, x0, y0, love.timer.getTime() % (2 * BLINK) < BLINK) end
    if empty then label(ui, view, empty, box.x + math.floor(box.w / 2), box.y + math.floor(box.h / 2) - 7) end
    if #atlas.pages > 1 and #spots.regions == 1 then
      label(ui, view, page.name, box.x + box.w - 8 - math.floor(ui.width(page.name, true) / 2), box.y + box.h - 16)
    end
  end)
end

-- A button of the pad's shoulders, 11 wide.
local function key(ui, view, letter, x, y)
  ui.box(GREY, x, y + 1, 11, 10, 3)
  ui.box(WHITE, x, y, 11, 10, 3)
  view.device.middle(ui, letter, x + 6, y - 2, INK)
end

-- The regions between L and R: the open one with the name of its page, and a
-- dot by each that has the Pokemon.
local function drawRegions(ui, view, box, spots)
  local page = spots:open()
  local names, room = {}, box.w - 2 * 18
  for i, region in ipairs(spots.regions) do
    names[i] = region == spots.region and page.name or region.name
    room = room - ui.width(names[i], true) - 8
  end
  local gap = math.floor(room / (#names + 1))
  local x, y = box.x + 18 + gap, box.y + box.h - BAR
  ui.box(INK, box.x, y, box.w, BAR)
  key(ui, view, "L", box.x + 3, y + 2)
  key(ui, view, "R", box.x + box.w - 14, y + 2)
  for i, region in ipairs(spots.regions) do
    local w, isOpen, has = ui.width(names[i], true) + 8, region == spots.region, region.own > 0
    if isOpen then ui.box(WHITE, x - 4, y + 1, w + 7, BAR - 2, 3) end
    if has then ui.box(LIT.land, x, y + 5, 5, 5, 2) else ui.box(GREY, x + 1, y + 7, 3, 1) end
    ui.text(names[i], x + 8, y - 1, isOpen and INK or has and WHITE or GREY, true)
    x = x + w + gap
  end
end

-- The place in hand: how to get it there, its levels and how often.
local function drawFoot(ui, view, foot, spots)
  local place, theme = spots:place(), view.theme
  local ink, soft = theme.ink or ui.INK, theme.soft or theme.mid
  local x, y = foot.x, foot.y
  if place or #spots.regions > 1 then ui.textTo(foot.right, "SELECT LIST", y + 9, soft) end
  if not place then
    local others = spots:elsewhere()
    if #others > 0 then ui.text("FOUND IN " .. table.concat(others, ", "), x + 3, y - 1, ink, true) end
    return
  end
  local row, places = place.rows[1], spots.region.places
  for _, way in ipairs(place.ways) do
    view.tile(ui, view, way, x, y + 3)
    x = x + 18
  end
  local words = row.note or view.levels(row)
  ui.text(place.name, x + 3, y - 1, row.guest and (theme.guest or ui.ORANGE) or ink, true)
  ui.text(words, x + 3, y + 9, soft, true)
  if not row.note then
    x = x + 11 + ui.width(words, true)
    ui.text(view.percent(view.best(row)), x, y + 9, ink, true)
    x = x + 3 + ui.width(view.percent(view.best(row)), true)
    if row.side then ui.drawing(view.icons.HOURS[row.side], x, y + 13) end
  end
  if #places > 1 then
    local count, w = ("%d/%d"):format(spots.region.at, #places), ui.width("{A_BUTTON}", true)
    if not theme.ink then ui.box(theme.dark, foot.right - w - 1, y, w + 2, 12, 4) end
    ui.textTo(foot.right, "{A_BUTTON}", y - 1, ui.WHITE)
    ui.textTo(foot.right - w - 5, count, y - 1, ink)
  end
end

function MapPage.draw(ui, view, box, spots)
  local several = #spots.regions > 1
  drawMap(ui, view, several and { x = box.x, y = box.y, w = box.w, h = box.h - BAR } or box, spots)
  if several then drawRegions(ui, view, box, spots) end
  drawFoot(ui, view, box.foot, spots)
end

-- Runs `paint` with nothing drawn out of the box.
function MapPage.within(x, y, w, h, paint)
  local G = love.graphics
  local left, top = G.transformPoint(x, y)
  local right, bottom = G.transformPoint(x + w, y + h)
  G.push("all")
  G.intersectScissor(left, top, right - left, bottom - top)
  paint()
  G.pop()
end

return MapPage
