-- The maps of the WHERE tab: the pages the game has, or the ones of a mod
-- that joins several regions (A Tale Across the Sea's `regionMaps()`).
--
-- A page is { region, name, image(), squares() }: a picture of 224 by 120
-- pixels, 28 by 15 squares of 8, and by a place's name the squares it takes,
-- { x, y, inside } from 0; `inside` for a cave or a tower that is in a square
-- of another place.  `region` is nil in a game with only one.
local Atlas = {}
Atlas.__index = Atlas

Atlas.WIDTH, Atlas.HEIGHT, Atlas.SQUARE = 224, 120, 8
local COLUMNS, ROWS = Atlas.WIDTH / Atlas.SQUARE, Atlas.HEIGHT / Atlas.SQUARE

Atlas.PARTS = {
  Kit = "ui.game3.rse.scene_kit",
  KantoMap = "import.gba.region_map_extract",
  HoennMap = "ui.game3.rse.region_map",
}

-- Adds a square; what is inside another place gives way to the same name
-- outside.
local function add(out, name, x, y, inside)
  if not name or name == "" then return end
  local own = out[name]
  if own and inside and not own[1].inside then return end
  if not own or own[1].inside and not inside then own = {} end
  own[#own + 1] = { x = x, y = y, inside = inside }
  out[name] = own
end

-- A picture of the page's size, painted by `paint()`.
local function canvas(paint)
  local G = love.graphics
  local out = G.newCanvas(Atlas.WIDTH, Atlas.HEIGHT)
  out:setFilter("nearest", "nearest")
  G.push("all")
  G.reset()
  G.setCanvas(out)
  paint(G)
  G.pop()
  return out
end

-- Emerald's, Ruby's and Sapphire's: the land is at 8, 16 of their picture, and
-- the caves are in a list of their own.
local HOENN = { x = 8, y = 16 }
local function hoennSquares(parts)
  local map, sections, out = parts.HoennMap, parts.Mapsec, {}
  for y = 0, ROWS - 1 do
    for x = 0, COLUMNS - 1 do
      add(out, sections.name(map.mapSecAt(x + map.CURSOR_X_MIN, y + map.CURSOR_Y_MIN)), x, y)
    end
  end
  for id = 0, sections.count() - 1 do
    local place = sections.entry(id)
    if place and place.x and place.x + place.y > 0 and place.x < COLUMNS and place.y < ROWS then
      for i = 0, (place.width or 1) - 1 do add(out, sections.name(id), place.x + i, place.y, true) end
    end
  end
  return out
end

local function hoennPage(parts, region)
  return { region = region, name = "HOENN", squares = function() return hoennSquares(parts) end,
    image = function()
      local layer = parts.HoennMap.manifest().layers.map
      local picture = parts.Kit.image(layer.png or layer)
      return canvas(function(G) G.draw(picture, -HOENN.x, -HOENN.y) end)
    end }
end

-- FireRed's and LeafGreen's: 22 by 15 squares from 32, 32 of a picture with
-- land from 24 to 216.  They go in the middle, and the edges go on to the
-- sides.  A button of the game's is painted on the sea.
local KANTO = { x = 8, y = 32, left = 24, right = 216, columns = 22, shift = 3, button = { 196, 132, 16, 16 } }
local KANTO_PAGES = { [0] = "KANTO", "SEVII 1-3", "SEVII 4-5", "SEVII 6-7" }

local function kantoImage(picture)
  local def = KANTO
  return canvas(function(G)
    local function part(x, y, w, h, toX, toY, wide)
      G.draw(picture, G.newQuad(x, y, w, h, picture:getDimensions()), toX - def.x, toY - def.y, 0, wide or 1, 1)
    end
    part(def.left, 0, def.right - def.left, 160, def.left, 0)
    part(def.left, 0, 1, 160, def.x, 0, def.left - def.x)
    part(def.right - 1, 0, 1, 160, def.right, 0, def.left - def.x)
    local x, y, w, h = unpack(def.button)
    part(x, y - h, w, h, x, y)
  end)
end

local function kantoSquares(parts, layout)
  local out, nothing = {}, parts.KantoMap.MAPSEC_NONE
  for _, layer in ipairs({ "map", "dungeon" }) do
    for y = 0, ROWS - 1 do
      for x = 0, KANTO.columns - 1 do
        local id = layout[layer][y][x]
        if id ~= nothing then
          add(out, parts.Sections.getPlaceName(nil, id), x + KANTO.shift, y, layer == "dungeon" or nil)
        end
      end
    end
  end
  return out
end

local function kantoPages(parts)
  parts.KantoMap.ensureGenerated()
  local out = {}
  for i = 0, #KANTO_PAGES do
    local layout = parts.KantoMap.LAYOUTS[i]
    out[#out + 1] = { name = KANTO_PAGES[i], squares = function() return kantoSquares(parts, layout) end,
      image = function()
        return kantoImage(parts.Kit.image("data/generated/gba/region_map/" .. layout.name .. "_map.png"))
      end }
  end
  return out
end

local function ownPages(parts, region)
  return parts.Profile.active().family == "rse" and { hoennPage(parts, region) } or kantoPages(parts)
end

-- Places the maps do not name, and the one each is in.
local WITHIN = { ["S.S. ANNE"] = "VERMILION CITY", ["SILPH CO."] = "SAFFRON CITY" }
for name in ("MONEAN LIPTOO WEEPTH DILFORD SCUFIB RIXY VIAPOIS"):gmatch("%S+") do
  WITHIN[name .. " CHAMBER"] = "TANOBY CHAMBERS"
end

local function addUnnamed(squares)
  for name, other in pairs(WITHIN) do
    for _, one in ipairs(not squares[name] and squares[other] or {}) do add(squares, name, one.x, one.y, true) end
  end
  return squares
end

-- The pages, each picture and list made once.  `foreign()`: the other mod's,
-- or nil; one of them without squares has the game's own places.  `region`:
-- the game's own, when there are more and nobody has their maps.
function Atlas.new(parts, foreign, region)
  local self = setmetatable({ pages = {} }, Atlas)
  local lent = foreign()
  local own = (not lent or #lent == 0) and ownPages(parts, region)
  for i, page in ipairs(own or lent) do
    self.pages[i] = { region = page.region, name = page.name, image = page.image,
      squares = addUnnamed(page.squares() or hoennSquares(parts)) }
  end
  return self
end

-- The page's picture.
function Atlas.picture(page)
  page.kept = page.kept or page.image()
  return page.kept
end

-- The page with the place `name` of `region`, its number and the squares; nil
-- when it is on none.
function Atlas:find(region, name)
  for i, page in ipairs(self.pages) do
    local squares = page.region == region and page.squares[name]
    if squares then return i, squares end
  end
end

-- The first page of `region`, or nil.
function Atlas:has(region)
  for i, page in ipairs(self.pages) do
    if page.region == region then return i end
  end
end

-- The same, or the first of all.
function Atlas:home(region) return self:has(region) or 1 end

return Atlas
