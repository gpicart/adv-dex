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
--   filters(ui, view, title)   draws what is behind the filters.
local Skins = {}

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
    cover = m["dex.Cover"].draw, entry = deviceEntry(m), filters = m["dex.Device"].filters,
    spot = function() return { x = 10, y = 29, scale = 1 } end }
end

function Skins.notebook(m)
  local Notebook, pages = m["dex.Notebook"], m["dex.NotebookPages"]
  return { columns = 5, lines = 3, rows = pages.ROWS, textWidth = 186, theme = Notebook.theme,
    look = Notebook, filters = Notebook.filters, cover = m["dex.NotebookList"].draw,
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
    look = Dark, filters = Dark.filters, cover = m["dex.DarkList"].draw,
    spot = function(view) return view.tab ~= "EVO" and { x = 112, y = 18, scale = 2 } or nil end,
    entry = function(ui, view)
      Dark.draw(ui, view)
      if view.locked() then return view.device.middle(ui, "CATCH IT TO SEE THEM", 120, 76, ui.WHITE) end
      pages[view.tab](ui, view, view.page())
    end }
end

function Skins.of(m, style) return (Skins[style] or Skins.device)(m) end

return Skins
