-- What a mod asks Advance Wild, with the game's own answers when it is not
-- installed.
local WildLink = {}

-- `find()` answers Advance Wild's exports, or nil.
function WildLink.new(find)
  local link = {}

  -- WILD's value.
  function link.mode()
    local wild = find()
    return wild and wild.option("wild") or "game"
  end

  -- The guests of a map by its encounter table: their slots by field, or nil.
  function link.guests(header)
    if not (header and header.mapGroup) or link.mode() == "game" then return nil end
    local wild = find()
    if wild.guestsOf then return wild.guestsOf(header) end
    return wild.guests()[header.mapGroup .. ":" .. header.mapNum]  -- Advance Wild before two regions
  end

  -- One encounter in this many is a guest.
  function link.guestOdds()
    local wild = find()
    return wild and wild.guestOdds or 1
  end

  -- "night" or "day", nil when the hour does not count.
  function link.hour()
    local wild = find()
    return wild and wild.hour()
  end

  -- What marks a map's Pokemon by the hour, for Ways.of; `when`: with the
  -- shares of "day" or "night", or with this hour's (true).
  function link.marker(mapId, when)
    local wild = find()
    local mark = wild and wild.marker(mapId, when == true)
    if not mark or type(when) ~= "string" then return mark end
    return function(key, rows)
      mark(key, rows)
      for _, row in ipairs(rows) do row.share = row[when] or row.share end
    end
  end

  -- The legendaries' spots.
  function link.legends()
    local wild = find()
    return wild and wild.legends() or {}
  end
  return link
end

return WildLink
