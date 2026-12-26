# Advance Debug

A debug menu to test Advance Moves, Advance Challenge, Advance Dex, Advance Day and A Tale Across the Sea by hand, in Ruby, Sapphire, Emerald, FireRed and LeafGreen. It is a development tool: it is in no Release and not in the mod index. The plan is [docs/dev/debug-plan.md](../docs/dev/debug-plan.md).

It opens with the DEBUG row at the end of START. The buttons are on each page's last line; tabs change with SELECT (in Ruby, Sapphire and Emerald with L and R too: in FireRed and LeafGreen those open the game's HELP).

- **Warp to map**: every map of the game, by place. It lands where Fly does, or beside a door, or on the widest ground; a map that is all water is landed on surfing.
- **Party**: add a Pokemon, or change one: species, level, moves (the ones it learns, or every move there is), held item, nature, ability, gender, shiny, IVs, EVs (510 in all, as in the game), friendship, its place. A change leaves the rest as it was, and heals the Pokemon.
- **Items**: every item, a tab a pocket, with how many the bag holds; every TM and HM in one row. What another mod adds is there too.
- **Money** and **Coins**.
- **Story**: the marks of a save's progress. Badges, League won, the Pokedex, the National Dex, the event tickets (with the flag that lets the ferry sail), the Pokedex's seen and caught by groups, and the trainers beaten, this map's one by one or all of them reset. It sets marks and does not play the story: people stay where their own flags put them. In Hoenn the ferry asks for the League; in FireRed and LeafGreen the tickets page has a row that makes Vermilion's ferry sail.
- **Clock**: the hour and the minute, on the same day, in Ruby, Sapphire and Emerald. It says which tide Shoal Cave has on entering, and whether Eevee evolves by friendship into Espeon or Umbreon. This is the game's clock, the one of berries and tides; the sky's is on Advance Day's page.
- **Battle**: the bosses, every other trainer by class, or a wild Pokemon made to measure (species, level, moves, shiny). A fights and START shows the team without fighting, as the battle would build it now with the mods and options that are on; from there the team can be copied to the party, in place of what it had. A loss does not black out. The party, bag, money, Pokedex and flags come back after it, unless "After the battle" says to keep what changed; a Pokemon caught stays. The levels on the lists are the game's own.
- **Switches**: no wild encounters (fishing and Rock Smash still find Pokemon), walk through walls, and trainers do not see you. They are off each time the game starts.
- **Heal party**: HP, PP and status.
- **Advance Moves** (when any part of the pack is installed), in two tabs, with what the installed ones have. **Options**: the ones of the game's MODS screen, changed in place; they are the game's, not the save's, and the ones the mods read only at the start say so. **Tests**:
  - *Teach a new move*: any of them to anyone in the party, able to learn it or not.
  - *Every new TM* and *Every new item*: one of each that the bag lacks.
  - *Go to a tutor*: in front of any of the five, with the badges it asks for.
  - *Meet Mr. EV's family*: in the Pokemon Center where they are, with three badges and as if for the first time, so their scene plays again. Beside A Tale Across the Sea, in either region.
  - *See animations*: a battle that plays a move from both sides and ends by itself, or every new move in a row; B ends it before. The game's own moves are on the second tab.
  - *Foe of high Defense*, *Foe of high Sp. Def* and *Double battle* (one of each): a Magikarp of the lead's level that only splashes. Its hard side takes several times less than the soft one, so a move's damage tells its category.
- **Advance Challenge** (when any part of the pack is installed), in two tabs, with what the installed ones have. **Options**: the mods' own, changed in place. **Tests**:
  - *Fight a boss*: pick a difficulty, a trainer Pokedex and a number of badges at the top (gold is chosen, the rest is the save's own), then the boss. START shows the team they make. The save gets its own back after the battle.
  - *The same boss again*: the last one from here, under the same choices.
  - *What the AI thought*: every choice of the last trainer battle, with the score of each move, the Pokemon of both sides and the rules of Advance Challenge that spoke. The highest score is chosen, by lot when several tie. A double battle does not tell its scores.
  - *Level cap now*, and *Raise the party to it*: whoever is under it goes up; nobody goes down.
- **Advance Dex** (when any part of the pack is installed), in two tabs, with what the installed ones have. **Options**: the mods' own, changed in place. **Tests**:
  - *Guests on every encounter*, instead of 1 in 4. Where a map's only guests are starters or fossils, some encounters are still its own. Off again when the game starts.
  - *Next wild one shiny*: once, whatever SHINY ODDS says.
  - *DexNav's chain*: its number for any species of this map; 0 ends it.
  - *Go to a legendary*: it is there even with no badges, or caught before. The list is the one of WILD's value: NATIONAL has them all.
  - *Bring every legendary back*: the ones Advance Wild adds and the event islands', caught or fainted, from the next map on. They still wait for their badges or the League. The game's other legendaries and the ones that roam are left alone.
  - *Pokedex models*: has it or not. Without it, the gym leader or the professor gives it again.
  - *Caught, from the first*: exactly that many caught, in the region's order; the rest are not. Those seen stay seen.
  - *Evolution items*: one of each that the bag lacks.
- **Advance Day** (when it is installed), in two tabs. **Options**: the mod's own, changed in place. **Tests**: the *Hour* and the *Minute* of the sky, and a jump to the start of the morning, the day, the evening or the night. With DAY LENGTH on REAL they stay as they are.

- **A Tale Across the Sea** (when it is installed): Kanto, Hoenn and, in a version that has it, Johto, the one you are in first.
  - *Sail to* any of them: as the boat does, with that region's story ready to start the first time.
  - *Warp in* any: its places alone. *Warp to map*, on the first page, has those of the region you are in.
  - *Its badges*, a mark each, one by one or all of them, and *its League won*. Story's badges and League are Hoenn's. Johto has no League yet.

## For the other pages

`mod.find("adv_debug").exports.fight` starts battles with the same way back: `fight:trainer(id, opts)` for a trainer of the game, `fight:start(foe, opts)` for any foe the engine's `BattleBridge.start` takes (`opts.wild`, `opts.double`). `opts.onOver(result)` runs after the game is put back, so an option changed for one battle can be restored there.

## The save

The menu changes the game being played. The first change of a session copies the saved game beside itself as `save_<game>.lua.pre-debug` and never overwrites a copy that is already there. To go back, close the game and rename the copy over the save. Use a save you do not mind losing anyway.

## Build

    tools/release.sh --dev     # dist-dev/adv_debug-<version>.zip, from HEAD
