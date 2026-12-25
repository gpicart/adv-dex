-- The regional Pokedexes of the game: the one it has, or one for each region
-- when a mod joins several in one adventure.  Pure Lua.
--
-- A mod with regions exports `pokedexBooks()`: the books to show now, the
-- player's region first, each { id, name, game, family, last, numberOf(species),
-- owns(mapId), open() }.  `game` and `family` are whose tables it is like
-- ("firered" and "frlg"), and open() has the game's own Pokedex on it.
local Books = {}
Books.__index = Books

-- `foreign()`: what the other mod answers, or nil.  `own()`: the game's own
-- book.
function Books.new(foreign, own)
  return setmetatable({ foreign = foreign, own = own }, Books)
end

function Books:list()
  local books = self.foreign()
  return books and #books > 0 and books or { self.own() }
end

-- Every region's, also those the player has not been to.
function Books:all()
  local books = self.foreign(true)
  return books and #books > 0 and books or { self.own() }
end

-- The book of the region of map `id`; nil with only one.
function Books:regionOf(id)
  local books = self:all()
  if #books < 2 then return nil end
  for _, book in ipairs(books) do
    if book.owns(id) then return book.id end
  end
end

-- The rows of a WHERE tab by region, the player's first: each page of `fit`
-- rows starts with a row that says which.  The ones of no region go last.
function Books:pages(rows, fit)
  local books, groups = self:all(), {}
  if #books < 2 then return rows end
  for _, book in ipairs(books) do groups[#groups + 1] = { id = book.id, name = book.name, game = book.game } end
  groups[#groups + 1] = { name = "ANYWHERE" }
  local out = {}
  for _, group in ipairs(groups) do
    local own = {}
    for _, row in ipairs(rows) do
      if row.region == group.id then own[#own + 1] = row end
    end
    if group.id or #own < #rows then Books.addPages(out, group, own, fit) else return rows end
  end
  return out
end

local function pad(out, fit)
  while #out % fit > 0 do out[#out + 1] = { blank = true } end
end

function Books.addPages(out, group, rows, fit)
  local each = fit - 1
  for at, row in ipairs(rows) do
    if (at - 1) % each == 0 then
      pad(out, fit)
      out[#out + 1] = { title = group.name, game = group.game, page = (at - 1) / each + 1,
        pages = math.ceil(#rows / each) }
    end
    out[#out + 1] = row
  end
end

return Books
