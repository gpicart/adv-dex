# Advance Debug

A debug menu to test Advance Moves, Advance Challenge and Advance Dex by hand, in Ruby, Sapphire, Emerald, FireRed and LeafGreen. It is a development tool: it is in no Release and not in the mod index. The plan is [docs/dev/debug-plan.md](../docs/dev/debug-plan.md).

It opens with the DEBUG row at the end of START. The buttons are on each page's last line; tabs change with SELECT (in Ruby, Sapphire and Emerald with L and R too: in FireRed and LeafGreen those open the game's HELP).

- **Warp to map**: every map of the game, by place. It lands where Fly does, or beside a door, or on the widest ground; a map that is all water is landed on surfing.
- **Party**: add a Pokemon, or change one: species, level, moves (the ones it learns, or every move there is), held item, nature, ability, gender, shiny, IVs, EVs (510 in all, as in the game), friendship, its place. A change leaves the rest as it was, and heals the Pokemon.
- **Items**: every item, a tab a pocket, with how many the bag holds; every TM and HM in one row. What another mod adds is there too.
- **Money** and **Coins**.
- **Story**: the marks of a save's progress. Badges, League won, the Pokedex, the National Dex, the event tickets (with the flag that lets the ferry sail), the Pokedex's seen and caught by groups, and the trainers beaten, this map's one by one or all of them reset. It sets marks and does not play the story: people stay where their own flags put them. In Hoenn the ferry asks for the League; in FireRed and LeafGreen the tickets page has a row that makes Vermilion's ferry sail.
- **Clock**: the hour and the minute, on the same day, in Ruby, Sapphire and Emerald. It says which tide Shoal Cave has on entering, and whether Eevee evolves by friendship into Espeon or Umbreon.
- **Battle**: the bosses, every other trainer by class, or a wild Pokemon made to measure (species, level, moves, shiny). A fights and START shows the team without fighting, as the battle would build it now with the mods and options that are on; from there the team can be copied to the party, in place of what it had. A loss does not black out. The party, bag, money, Pokedex and flags come back after it, unless "After the battle" says to keep what changed; a Pokemon caught stays. The levels on the lists are the game's own.
- **Switches**: no wild encounters (fishing and Rock Smash still find Pokemon), walk through walls, and trainers do not see you. They are off each time the game starts.
- **Heal party**: HP, PP and status.

## For the other pages

`mod.find("adv_debug").exports.fight` starts battles with the same way back: `fight:trainer(id, opts)` for a trainer of the game, `fight:start(foe, opts)` for any foe the engine's `BattleBridge.start` takes (`opts.wild`, `opts.double`). `opts.onOver(result)` runs after the game is put back, so an option changed for one battle can be restored there.

## The save

The menu changes the game being played. The first change of a session copies the saved game beside itself as `save_<game>.lua.pre-debug` and never overwrites a copy that is already there. To go back, close the game and rename the copy over the save. Use a save you do not mind losing anyway.

## Build

    tools/release.sh --dev     # dist-dev/adv_debug-<version>.zip, from HEAD
