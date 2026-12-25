-- The new Pokedex's drawings, as rows of characters like the DexNav's
-- (src/shared/Icons.lua).  Pure data.
local Marks = {}

local O = { 40, 44, 64 }

-- The tabs' pictures, 9x9; `w` takes the tab's colour.
Marks.TABS = {
  INFO = {
    "...www...", "...www...", ".........", "..wwww...", "...www...", "...www...", "...www...", "..wwwww..",
    ".........",
  },
  WHERE = {
    "..wwwww..", ".wwwwwww.", ".ww...ww.", ".ww...ww.", ".wwwwwww.", "..wwwww..", "...www...", "....w....",
    ".........",
  },
  STATS = {
    "......ww.", "......ww.", "...ww.ww.", "...ww.ww.", "...ww.ww.", "ww.ww.ww.", "ww.ww.ww.", "ww.ww.ww.",
    ".........",
  },
  EVO = {
    "....w....", "...www...", "..wwwww..", ".wwwwwww.", "...www...", "...www...", "...www...", "...www...",
    ".........",
  },
  MOVES = {
    ".......ww", "......www", ".....www.", "w...www..", "ww.www...", ".wwww....", "..www....", ".ww.ww...",
    "ww.......",
  },
}

-- How to get one that is not wild, 12x12 on a tile of its own colours.
Marks.SOURCES = {
  gift = {
    tile = { 248, 224, 228 }, edge = { 216, 112, 128 },
    ink = { o = O, r = { 224, 72, 88 }, d = { 176, 40, 64 }, y = { 248, 208, 72 } },
    rows = {
      "............", "...oo..oo...", "..oyyooyyo..", "...oyyyyo...", ".oooooooooo.", ".orrryyrrro.",
      ".oooooooooo.", "..orryyrdo..", "..orryyrdo..", "..orryyrdo..", "..oooooooo..", "............",
    },
  },
  egg = {
    tile = { 244, 240, 220 }, edge = { 176, 168, 112 },
    ink = { o = O, w = { 252, 248, 232 }, s = { 216, 208, 176 }, g = { 104, 184, 96 } },
    rows = {
      "....oooo....", "...owwwwo...", "..owwwwwwo..", "..owggwwwo..", ".owwggwwwso.", ".owwwwwggso.",
      ".owwwwwggso.", ".owggwwwwso.", ".owggwwwsso.", "..owwwwsso..", "...oossoo...", ".....oo.....",
    },
  },
  battle = {
    tile = { 250, 236, 200 }, edge = { 216, 160, 48 },
    ink = { o = O, y = { 248, 200, 56 }, l = { 252, 236, 152 }, d = { 208, 144, 32 } },
    rows = {
      ".....oo.....", "....olyo....", "....olyo....", ".ooolyyyooo.", "olllyyyyyydo", ".olyyyyyydo.",
      "..oyyyyydo..", "..olyyyydo..", ".olyyyyyydo.", ".oyydoodyyo.", ".odoo..oodo.", "..o......o..",
    },
  },
  evolve = {
    tile = { 224, 240, 236 }, edge = { 88, 168, 152 },
    ink = { o = O, g = { 64, 176, 152 }, l = { 152, 224, 200 } },
    rows = {
      ".....oo.....", "....olgo....", "...olgggo...", "..olgggggo..", ".olgggggggo.", ".ooolgggooo.",
      "...olggo....", "...olggo....", "...olggo....", "...olggo....", "...oooo.....", "............",
    },
  },
  trade = {
    tile = { 224, 232, 250 }, edge = { 104, 136, 216 },
    ink = { o = O, r = { 224, 72, 72 }, b = { 64, 112, 216 } },
    rows = {
      ".......oo...", ".oooooooro..", ".orrrrrrrro.", ".oooooooro..", ".......oo...", "............",
      "...oo.......", "..obooooooo.", ".obbbbbbbbo.", "..obooooooo.", "...oo.......", "............",
    },
  },
  prize = {
    tile = { 250, 240, 208 }, edge = { 200, 160, 64 },
    ink = { o = O, y = { 240, 192, 56 }, l = { 252, 232, 136 }, d = { 192, 136, 32 } },
    rows = {
      "....oooo....", "..oollyyoo..", ".olyyyyyydo.", ".oyyoooyydo.", "olyyoyyoyydo", "olyyoooyyydo",
      "olyyoyyyyydo", "olyyoyyyyydo", ".oyyyyyyydo.", ".oyyyyyyddo.", "..ooddddoo..", "....oooo....",
    },
  },
  ticket = {
    tile = { 232, 224, 248 }, edge = { 144, 112, 208 },
    ink = { o = O, p = { 168, 136, 232 }, l = { 224, 208, 252 }, w = { 248, 248, 248 } },
    rows = {
      "............", "............", "oooooooooooo", "olllllollllo", ".oppppwpppo.", ".opwwpopppo.",
      ".opwwpwpppo.", ".oppppopppo.", "opppppwppppo", "oooooooooooo", "............", "............",
    },
  },
}

return Marks
