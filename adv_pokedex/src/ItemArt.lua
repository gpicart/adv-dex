-- The mod's own items' pictures in the bag, 24x24, one letter per pixel
-- ("." is see-through).  The games' packs hold none for them: FireRed and
-- LeafGreen would show nothing and Emerald its "go back" arrow; Ruby and
-- Sapphire's bag draws no item.
local ItemArt = {}

local SIZE = 24

ItemArt.PICTURES = {
  FIELD_NOTEBOOK = {
    colors = {
      o = { 49, 33, 33 }, b = { 156, 90, 49 }, l = { 206, 132, 74 }, d = { 115, 66, 41 }, p = { 247, 239, 206 },
      s = { 206, 189, 148 }, g = { 181, 181, 198 }, r = { 222, 66, 66 }, w = { 255, 255, 255 }, k = { 57, 57, 74 },
    },
    rows = {
      "........................",
      "........................",
      "......oooooooooooooo....",
      ".....ollllllllllllldo...",
      "...ggglbbbbbbbbbbbbdoo..",
      "...oooblbbbbbbbbbbbdpo..",
      ".....olbbbbbbbbbbbbdpo..",
      "...ggglbbbbooooobbbdpo..",
      "...ooobbbborrrrrobbdpo..",
      ".....olbborrwrrrrobdpo..",
      ".....olbborrrrrrrobdpo..",
      "...ggglbbokkkokkkobdpo..",
      "...ooobbbowwkkkwwobdpo..",
      ".....olbbowwwwwwwobdpo..",
      ".....olbbbowwwwwobbdpo..",
      "...ggglbbbbooooobbbdpo..",
      "...ooobbbbbbbbbbbbbdpo..",
      ".....olbbbbbbbbbbbbdpo..",
      "...ggglbbbbbbbbbbbbdpo..",
      "...ooobdddddddddddddpo..",
      ".....ossssssssssssssso..",
      "......ooooooooooooooo...",
      "........................",
      "........................",
    },
  },
  DARK_CASE = {
    colors = {
      o = { 16, 16, 33 }, n = { 49, 57, 99 }, l = { 99, 107, 165 }, d = { 33, 33, 66 }, h = { 255, 189, 115 },
      r = { 222, 74, 57 }, w = { 255, 255, 255 }, k = { 57, 57, 74 },
    },
    rows = {
      "........................",
      "........................",
      ".....ooooooooooooo......",
      "....olllllllllllllo.....",
      "....olnnnnnnhrrrrdo.....",
      "....olnnnnnnhrrrrdo.....",
      "....olnnnnnhrrrrndo.....",
      "....olnnnooooorrndo.....",
      "....olnnorrrrronndo.....",
      "....olnorwrrrrrondo.....",
      "....olnorrrrrrrondo.....",
      "....olnokkkokkkondo.....",
      "....olnowwkkkwwondo.....",
      "....olnowwwwwwwondo.....",
      "....olnnowwwwwonndo.....",
      "....olnhrooooonnndo.....",
      "....olnhrrrrnnnnndo.....",
      "....olhrrrrnnnnnndo.....",
      "....olhrrrrnnnnnndo.....",
      "....olddddddddddddo.....",
      ".....ooooooooooooo......",
      "........................",
      "........................",
      "........................",
    },
  },
  DEX_CASE = {
    colors = {
      o = { 41, 24, 33 }, r = { 214, 57, 57 }, l = { 255, 132, 115 }, d = { 148, 33, 49 }, w = { 255, 255, 255 },
      c = { 99, 189, 247 }, b = { 41, 107, 206 }, y = { 255, 214, 74 }, g = { 90, 206, 107 }, s = { 156, 222, 181 },
      m = { 222, 255, 231 },
    },
    rows = {
      "........................",
      "........................",
      ".....ooooooooooooo......",
      "....olllllllllllllo.....",
      "....olrroooorrrrrdo.....",
      "....olrowwcboryrgdo.....",
      "....olrowccborrrrdo.....",
      "....olrocccborrrrdo.....",
      "....olroccbborrrrdo.....",
      "....olrroooorrrrrdo.....",
      "....olddddddddddddo.....",
      "....olrrrrrrrrrrrdo.....",
      "....olrooooooooordo.....",
      "....olrosssssssordo.....",
      "....olrosmsssssordo.....",
      "....olrosssssssordo.....",
      "....olrooooooooordo.....",
      "....olrrrrrrrrrrrdo.....",
      "....olrrdddrryyrrdo.....",
      "....olddddddddddddo.....",
      ".....ooooooooooooo......",
      "........................",
      "........................",
      "........................",
    },
  },
}

local function build(art)
  local data = love.image.newImageData(SIZE, SIZE)
  for y, row in ipairs(art.rows) do
    for x = 1, #row do
      local c = art.colors[row:sub(x, x)]
      if c then data:setPixel(x - 1, y - 1, c[1] / 255, c[2] / 255, c[3] / 255, 1) end
    end
  end
  local image = love.graphics.newImage(data)
  image:setFilter("nearest", "nearest")
  return image
end

-- The picture of an item by its number, nil for one that is not ours.
function ItemArt.source(numbers)
  local made = {}
  return function(number)
    local art = ItemArt.PICTURES[numbers[number]]
    if not art then return nil end
    made[number] = made[number] or build(art)
    return made[number]
  end
end

-- parts = { KantoBag, HoennBag, Items }: FireRed and LeafGreen's bag asks for
-- an image, Emerald's for the drawing.
function ItemArt.install(parts, numbers)
  local ours = ItemArt.source(numbers)
  local iconImage, drawItemIcon = parts.KantoBag.iconImage, parts.HoennBag.drawItemIcon
  function parts.KantoBag.iconImage(id, ...)
    return ours(parts.Items.toNumericId(id)) or iconImage(id, ...)
  end
  function parts.HoennBag.drawItemIcon(index, x, y, rotation, ox, oy, ...)
    local image = ours(index)
    if not image then return drawItemIcon(index, x, y, rotation, ox, oy, ...) end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(image, x, y, rotation or 0, 1, 1, ox or 0, oy or 0)
  end
end

return ItemArt
