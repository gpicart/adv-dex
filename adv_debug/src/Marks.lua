-- The marks the story leaves in the save, by the game's own names: flags,
-- variables, badges, the League, the National Dex and the ferry's tickets.
--
-- The game being played keeps them in the script engine's store; the
-- session's copy is only written again when the game is saved.
local Marks = {}
Marks.__index = Marks

Marks.BADGES = 8

-- Each game's event tickets: the item and the flag that lets the ferry sail.
local EON, AURORA, MYSTIC, MAP = "ITEM_EON_TICKET", "ITEM_AURORA_TICKET", "ITEM_MYSTIC_TICKET", "ITEM_OLD_SEA_MAP"
local HOENN = { { label = "Eon Ticket", place = "Southern Island", item = EON, flag = "FLAG_SYS_HAS_EON_TICKET" } }
local KANTO = {
  { label = "Mystic Ticket", place = "Navel Rock", item = MYSTIC, flag = "FLAG_ENABLE_SHIP_NAVEL_ROCK" },
  { label = "Aurora Ticket", place = "Birth Island", item = AURORA, flag = "FLAG_ENABLE_SHIP_BIRTH_ISLAND" },
}
Marks.TICKETS = {
  ruby = HOENN, sapphire = HOENN, firered = KANTO, leafgreen = KANTO,
  emerald = {
    { label = "Eon Ticket", place = "Southern Island", item = EON, flag = "FLAG_ENABLE_SHIP_SOUTHERN_ISLAND" },
    KANTO[1], KANTO[2],
    { label = "Old Sea Map", place = "Faraway Island", item = MAP, flag = "FLAG_ENABLE_SHIP_FARAWAY_ISLAND" },
  },
}

-- What Vermilion's ferry asks of the story before it looks at a ticket: the
-- S.S. Anne gone, and the errands of the first Sevii Islands done.
Marks.FERRY = {
  { var = "VAR_MAP_SCENE_VERMILION_CITY", value = 3 },
  { var = "VAR_MAP_SCENE_ONE_ISLAND_POKEMON_CENTER_1F", value = 5 },
}

-- `parts`: Bag, Constants, Dex, Flags, PokedexData, Profile, Runtime, Space.
function Marks.new(parts) return setmetatable({ parts = parts }, Marks) end

function Marks:session() return self.parts.Runtime.getSession() end

function Marks:id(kind, name)
  return self.parts.Constants.active(self:session()):require(kind, name)
end

function Marks:flag(name)
  return self.parts.Flags.getFlag(self.parts.Space.getStore(), nil, self:id("flags", name))
end

function Marks:setFlag(name, on)
  self.parts.Flags.setFlag(self.parts.Space.getStore(), nil, self:id("flags", name), on)
end

function Marks:var(name)
  return self.parts.Flags.getVar(self.parts.Space.getStore(), nil, self:id("vars", name))
end

function Marks:setVar(name, value)
  self.parts.Flags.setVar(self.parts.Space.getStore(), nil, self:id("vars", name), value)
end

-- ------------------------------------------------------------ badges

function Marks:badge(i) return self.parts.Flags.hasBadge(self.parts.Space.getStore(), i) end
function Marks:setBadge(i, on) self.parts.Flags.setBadge(self.parts.Space.getStore(), i, on) end
function Marks:badgeName(i) return self.parts.Flags.badgeInfo(i).name end
-- Not the engine's count, which has every region's badges with two of them.
function Marks:badgeCount()
  local count = 0
  for i = 1, Marks.BADGES do count = count + (self:badge(i) and 1 or 0) end
  return count
end

-- ------------------------------------------------ League and National Dex

function Marks:league() return self:flag("FLAG_SYS_GAME_CLEAR") end

function Marks:setLeague(on)
  self:setFlag("FLAG_SYS_GAME_CLEAR", on)
  self:session().game_cleared = on
end

function Marks:national()
  local session = self:session()
  return self.parts.PokedexData.isNationalUnlocked(session, session.dex)
end

-- The engine only knows how to turn it on, and in the session's copy.
function Marks:setNational(on)
  local session, rule = self:session(), self.parts.Profile.active().dex.national
  if on then
    self.parts.Dex.enableNational(session)
  else
    for _, key in ipairs({ "national", "nationalUnlocked", "isNationalUnlocked", "nationalMagic" }) do
      session.dex[key] = nil
    end
    session.national_dex_unlocked = nil
    if session.pokedex then session.pokedex.mode = 0 end
  end
  self:setFlag(rule.flag, on)
  self:setVar(rule.var, on and rule.value or 0)
end

-- ------------------------------------------------------------ the ferry

function Marks:tickets() return Marks.TICKETS[self.parts.Profile.active().id] end

function Marks:hasTicket(ticket)
  return self:flag(ticket.flag) and self.parts.Bag.has(self:session().bag, self:id("items", ticket.item), 1)
end

-- Fails when the bag has no room, and then sets nothing.
function Marks:setTicket(ticket, on)
  local bag, id = self:session().bag, self:id("items", ticket.item)
  if self.parts.Bag.set(bag, id, on and 1 or 0) ~= (on and 1 or 0) then error("no room in the bag", 0) end
  self:setFlag(ticket.flag, on)
end

-- nil in Hoenn, where the ferry only asks for the League.
function Marks:ferry()
  if self.parts.Profile.active().family == "rse" then return nil end
  for _, need in ipairs(Marks.FERRY) do
    if self:var(need.var) < need.value then return false end
  end
  return true
end

function Marks:openFerry()
  for _, need in ipairs(Marks.FERRY) do
    if self:var(need.var) < need.value then self:setVar(need.var, need.value) end
  end
end

return Marks
