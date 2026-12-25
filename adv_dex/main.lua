-- Advance Dex: the whole Pokedex in one save, without trades, for the Gen 3
-- games (docs/dev/split-plan.md).
--
-- A pack, with no code of its own.  Its manifest names the five mods it is
-- made of, so that the launcher offers each one from this repository's
-- Release.  It has no options and no save data, and changes nothing in the
-- game: this file only says in the log that the pack is there.
return function(mod)
  mod.log:info("%s: a pack, no code of its own", "Advance Dex")
end
