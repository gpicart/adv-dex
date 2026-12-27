-- The new Pokedex's models: how the list and the entry of each look.  The
-- values of DEX STYLE that are not the game's own Pokedex.
--
--   columns, lines   Pokemon on the list's screen;
--   rows             rows on a page of the tabs that can take several;
--   textWidth        of the entry's text;
--   textOnA          the entry's text shows on A;
--   look             the model's own brush, `view.look` for its pages;
--   theme(game)      the colours the shared parts use;
--   spot(view)       where an entry's page has the Pokemon, { x, y, scale }
--                    of its picture, or nil on one without it;
--   cover(ui, view), entry(ui, view)   draw them;
--   sheet(ui, view, title, word, types)   draws a page without tabs, for the
--                    filters and the size;
--   map, size        where the WHERE tab's map and the size go (MapPage.lua,
--                    SizePage.lua), and mapFrame(ui, view) what is around the
--                    map.
local Skins = {}

-- `entry`, with the map of WHERE and the size over it.
local function withPictures(m, skin)
  local entry = skin.entry
  function skin.entry(ui, view)
    if view.size then
      skin.sheet(ui, view, view.name, "SIZE", view.types)
      return m["dex.SizePage"].draw(ui, view, skin.size, view.compared())
    end
    if not view.onMap() then return entry(ui, view) end
    skin.mapFrame(ui, view)
    m["dex.MapPage"].draw(ui, view, skin.map, view.spots())
  end
  return skin
end

local function deviceEntry(m)
  return function(ui, view)
    view.device.draw(ui, view)
    if view.locked() then
      view.device.middle(ui, "CATCH IT TO SEE THEM", 162, 76, ui.INK)
    elseif view.tab == "STATS" then
      m["dex.StatsPage"].draw(ui, view, view.page())
    else
      m["dex.Pages"][view.tab](ui, view, view.page())
    end
  end
end

function Skins.device(m)
  return { columns = 8, lines = 4, rows = m["dex.Pages"].ROWS, textWidth = 144, theme = m["dex.Device"].theme,
    cover = m["dex.Cover"].draw, entry = deviceEntry(m), sheet = m["dex.Device"].sheet,
    map = { x = 6, y = 20, w = 228, h = 115, foot = { x = 9, y = 136, right = 231 } }, mapFrame = m["dex.Device"].wide,
    size = { x = 18, y = 25, w = 212, floor = 118 },
    spot = function(view) return not view.onMap() and { x = 10, y = 29, scale = 1 } or nil end }
end

function Skins.notebook(m)
  local Notebook, pages = m["dex.Notebook"], m["dex.NotebookPages"]
  return { columns = 5, lines = 3, rows = pages.ROWS, textWidth = 186, theme = Notebook.theme,
    look = Notebook, sheet = Notebook.sheet, cover = m["dex.NotebookList"].draw,
    map = { x = 21, y = 25, w = 188, h = 105, foot = { x = 22, y = 131, right = 207 } },
    mapFrame = function(ui, view)
      Notebook.draw(ui, view)
      ui.box(Notebook.theme().dark, 20, 24, 190, 107)
    end,
    size = { x = 24, y = 27, w = 204, floor = 116 },
    spot = function(view) return view.tab == "INFO" and { x = 27, y = 29, scale = 1 } or nil end,
    entry = function(ui, view)
      Notebook.draw(ui, view)
      if view.locked() then return view.device.middle(ui, "CATCH IT TO SEE THEM", 114, 76, ui.INK) end
      pages[view.tab](ui, view, view.page())
    end }
end

function Skins.dark(m)
  local Dark, pages = m["dex.Dark"], m["dex.DarkPages"]
  return { columns = 4, lines = 4, rows = pages.ROWS, textWidth = 222, textOnA = true, theme = Dark.theme,
    look = Dark, sheet = Dark.sheet, cover = m["dex.DarkList"].draw,
    map = { x = 6, y = 20, w = 228, h = 103, foot = { x = 9, y = 124, right = 231 } },
    mapFrame = function(ui, view)
      Dark.draw(ui, view)
      ui.box(Dark.BLACK, 0, 20, 240, 125)
    end,
    size = { x = 8, w = 224, floor = 122, mon = 0.27 },
    spot = function(view) return view.tab ~= "EVO" and not view.onMap() and { x = 112, y = 18, scale = 2 } or nil end,
    entry = function(ui, view)
      Dark.draw(ui, view)
      if view.locked() then return view.device.middle(ui, "CATCH IT TO SEE THEM", 120, 76, ui.WHITE) end
      pages[view.tab](ui, view, view.page())
    end }
end

function Skins.of(m, style) return withPictures(m, (Skins[style] or Skins.device)(m)) end

return Skins
