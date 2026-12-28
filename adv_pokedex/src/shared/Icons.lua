-- The DexNav's drawings, from gleaming_dexnav (Gleaming Crystal's DexNav):
-- a tile per way of meeting a Pokemon, by the areas' keys (shared/Areas.lua)
-- plus the land's other two looks, and the caught mark.
--
-- A drawing is rows of characters: "." is clear, any other character is a
-- colour of its `ink` table (RGB, 0-255).  Pure data.
local Icons = {}

local OUTLINE = { 40, 44, 64 }

-- 12x12, on a tile of the way's own colours.
Icons.WAYS = {
  land = {
    tile = { 222, 240, 212 }, edge = { 120, 176, 104 },
    ink = { o = OUTLINE, d = { 48, 128, 56 }, g = { 88, 176, 72 }, l = { 160, 216, 120 } },
    rows = {
      "............",
      "...o....o...",
      "..olo..olo..",
      "..ogo..ogo.o",
      ".oggo.oggolo",
      ".ogdgooggogo",
      "oggdgogdggdo",
      "ogddgogdgddo",
      "odgddodgddgo",
      "odddddddddo.",
      ".oooooooooo.",
      "............",
    },
  },
  cave = {
    tile = { 236, 226, 212 }, edge = { 168, 136, 104 },
    ink = { o = OUTLINE, b = { 152, 104, 64 }, l = { 200, 160, 112 }, k = { 32, 28, 40 }, d = { 112, 76, 48 } },
    rows = {
      "............",
      "....oooo....",
      "..oollbboo..",
      ".olbbbbbddo.",
      ".olbbkkbbdo.",
      "olbbkkkkbddo",
      "olbkkkkkkbdo",
      "obbkkkkkkddo",
      "obdkkkkkkddo",
      "odddkkkkdddo",
      ".oooooooooo.",
      "............",
    },
  },
  floor = {
    tile = { 238, 230, 220 }, edge = { 160, 128, 96 },
    ink = { o = OUTLINE, b = { 168, 112, 64 }, l = { 216, 168, 112 }, d = { 120, 80, 48 } },
    rows = {
      "oooooooooooo",
      "ollllbollllb",
      "obbbbdobbbbd",
      "oddddoodddoo",
      "ollbollllbol",
      "obbdobbbbdob",
      "oddoodddddoo",
      "ollllbollllb",
      "obbbbdobbbbd",
      "oddddoodddoo",
      "oooooooooooo",
      "............",
    },
  },
  water = {
    tile = { 214, 232, 248 }, edge = { 96, 152, 216 },
    ink = { o = OUTLINE, b = { 48, 112, 208 }, l = { 112, 176, 240 }, w = { 248, 248, 248 } },
    rows = {
      "............",
      "...www......",
      "..wllbw..ww.",
      ".wlbbbbwwlbw",
      ".lbboobbbbbo",
      "obbo..obbbo.",
      "............",
      "...www......",
      "..wllbw..ww.",
      ".wlbbbbwwlbw",
      ".lbboobbbbbo",
      "obbo..obbbo.",
    },
  },
  rocks = {
    tile = { 230, 232, 238 }, edge = { 144, 152, 168 },
    ink = { o = OUTLINE, g = { 136, 144, 160 }, l = { 200, 206, 218 }, d = { 88, 96, 112 } },
    rows = {
      "............",
      "............",
      "....oooo....",
      "...ollggo...",
      "..ollgggdo..",
      ".olggodggdo.",
      ".oggggodgdo.",
      "olgggggoddo.",
      "oggggggddddo",
      "odgggggdddo.",
      ".oooooooooo.",
      "............",
    },
  },
  old = {
    tile = { 240, 230, 214 }, edge = { 176, 136, 96 },
    ink = { o = OUTLINE, r = { 136, 88, 48 }, l = { 192, 144, 96 }, s = { 96, 104, 128 }, h = { 64, 72, 96 } },
    rows = {
      "..........ol",
      ".........olr",
      "........olr.",
      ".......olr.s",
      "......olr..s",
      ".....olr...s",
      "....olr....s",
      "...olr.....s",
      "..orr......s",
      ".orr.......s",
      "oro.....h..s",
      ".o......hhh.",
    },
  },
  good = {
    tile = { 220, 232, 248 }, edge = { 104, 144, 208 },
    ink = { o = OUTLINE, r = { 48, 96, 184 }, l = { 120, 168, 240 }, s = { 96, 104, 128 }, h = { 64, 72, 96 },
      k = { 232, 184, 40 } },
    rows = {
      "..........ol",
      ".........olr",
      "........olr.",
      ".......olr.s",
      "......olr..s",
      ".....olr...s",
      "....olr....s",
      "...okk.....s",
      "..okko.....s",
      ".orr.......s",
      "oro.....h..s",
      ".o......hhh.",
    },
  },
  super = {
    tile = { 248, 222, 218 }, edge = { 216, 104, 88 },
    ink = { o = OUTLINE, r = { 200, 48, 48 }, l = { 248, 120, 104 }, s = { 96, 104, 128 }, h = { 64, 72, 96 },
      k = { 232, 184, 40 }, w = { 248, 248, 248 } },
    rows = {
      "..........ol",
      ".........olr",
      "........olr.",
      ".......olr.s",
      "......olr..s",
      ".....olr...s",
      "...oooo....s",
      "..okwkko...s",
      "..okkkko...s",
      ".orooo.....s",
      "oro.....h..s",
      ".o......hhh.",
    },
  },
}

-- The Poke Ball of the ones caught.
Icons.BALL = {
  ink = { o = OUTLINE, r = { 224, 56, 48 }, w = { 248, 248, 248 } },
  rows = {
    "..oooo..",
    ".orrrro.",
    "orrrrrro",
    "ooowwooo",
    "ooowwooo",
    "owwwwwwo",
    ".owwwwo.",
    "..oooo..",
  },
}

-- The part of the day a Pokemon comes out more in.  The morning, a sun half
-- out, is only of the maps with a list of their own for it (MapHours.lua).
Icons.HOURS = {
  morning = {
    ink = { o = { 224, 72, 24 }, y = { 255, 152, 40 }, h = { 40, 44, 88 } },
    rows = {
      "...o...",
      ".o...o.",
      "..ooo..",
      "ooyyyoo",
      ".oyyyo.",
      "hhhhhhh",
      ".hhhhh.",
    },
  },
  day = {
    ink = { o = { 224, 72, 24 }, y = { 255, 152, 40 } },
    rows = {
      "o..o..o",
      "..ooo..",
      ".oyyyo.",
      "ooyyyoo",
      ".oyyyo.",
      "..ooo..",
      "o..o..o",
    },
  },
  night = {
    ink = { o = { 40, 44, 88 }, y = { 255, 228, 72 } },
    rows = {
      "..ooo..",
      ".oyyo..",
      "oyyo...",
      "oyyo...",
      "oyyyooo",
      ".oyyyyo",
      "..oooo.",
    },
  },
}

return Icons
