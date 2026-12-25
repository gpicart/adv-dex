# adv_debug: plan

A debug menu for the five Gen 3 games (Ruby, Sapphire, Emerald, FireRed, LeafGreen), to test Advance Moves, Advance Challenge and Advance Dex by hand without playing thirty hours for each check: warp, edit the party and the bag, put the save at a point of the League, fight anyone, and try what each mod adds.

Status: approved by gpicart 2026-12-24. Coded: all seven PRs.

## Decisions taken in the brainstorm

- **Its own mod in this repository**, `adv_debug/` beside `adv_dex/` (gpicart, 2026-12-24). One menu for the three mods. No mod depends on it, and it depends on none: a mod that is not installed has no page.
- **Development only.** It is never in a Release and has no entry in the mod index. `tools/release.sh` leaves it out; `tools/release.sh --dev` builds its zip alone.
- **Its look** is the one of the Crystal mods' debug menu (`gleaming_debug` in gpicart/gleaming-crystal-mods), on a 240x160 screen: its small font, twelve rows, a title bar that says DEV MOD, a footer with the keys. gpicart saw the mock-up.
- **It opens from START**, with a DEBUG row at the end (`ui.start_menu.items`).
- **The save is protected.** The first change of a session copies the save beside itself, and never overwrites an earlier copy.

## What comes from Crystal and what is new

The frame comes over: the page stack, the list and number pages, the small font, the backup. What touches the game is written again for Gen 3's records: numbers instead of names, the personality value, abilities, natures, EVs and IVs.

Maps, species, moves, items and trainers are read from the engine when the page opens, so what the other mods register (moves 355 and up, TM51 and up, new items) shows up by itself.

## The menu

| Page | What it does |
| --- | --- |
| Warp to map | Every map of the game, a tab per region, towns and routes first; a place with several maps opens them. The player lands beside the first door or at the fly spot |
| Party | A page per Pokemon: species, level, moves, held item, ability, nature, IVs, EVs, shiny, friendship, move to first, remove. Add a Pokemon; copy a trainer's team |
| Items | A tab per pocket, every item with its count; every TM and HM in one row |
| Money and coins | Both, by number |
| Story | Badges, League won, National Dex, event tickets, Pokedex seen and caught, trainers beaten |
| Clock | The hour, in Ruby, Sapphire and Emerald (Shoal Cave's tide, Espeon and Umbreon). FireRed and LeafGreen have none, so no row |
| Battle | Bosses, Trainers and Wild tabs. START shows the team without fighting (SELECT turns the tabs in FireRed and LeafGreen). A loss does not black out, and the party, bag, money and flags come back after it unless asked otherwise |
| Switches | No wild encounters, walk through walls, trainers do not see you. Off again each time the game starts |
| Heal party | As a Pokemon Center |

**Story sets marks, it does not play the story.** With "League won" on, what waits for the League opens, but the people of the story stay where their own flags put them. It is for a save one can lose, and the page says so.

Nature, ability, shiny and gender all come from the personality value, so changing one must keep the others. adv_dex's `src/Shiny.lua` already searches for such a value; the party page follows the same rule.

## A page for each mod

Each page has two tabs: **Options** (the mod's own options, changed in place) and **Tests**.

| Mod | Tests |
| --- | --- |
| Advance Moves | Teach any new move; every new TM; every new item; go to a tutor; see a move's animation in a battle that ends by itself; a dummy with high Defense or high Sp. Def; a double battle |
| Advance Challenge | See or fight a boss with the difficulty, badges and trainer Pokedex chosen there; the level cap now, and the party raised to it; what the AI thought on its last turn; the same boss again |
| Advance Dex | Guests always; next wild one shiny; the DexNav's chain; go to a legendary; bring every legendary back; the Pokedex's models; caught up to 60 or 150; the trade evolutions' items |
| Advance Day | The hour of the sky, by itself or by the parts of the day |

The pages live in `adv_debug/`, not in each mod: the three mods are known, and no debug code goes into what players download. They read the mods through `mod.find(id).exports`. What an export does not give yet (forcing a guest, the next shiny, the chain's number, the AI's scores) is added to that mod as a small plain export, in a pull request of its own repository when it is not this one.

Options are kept in two ways, and the page reads both: Advance Moves declares them with `mod.options`, Advance Challenge and Advance Dex keep them per save and answer `options()` and `setOption(key, value)`.

A boss chosen with another difficulty or badge count changes them only for that battle, and they are put back after it.

## Tooling

- `tools/release.py` packs every folder with a manifest: it gets a list of development-only mods to skip, and `--dev` packs those. `tools/public_check.sh` already fails when a mod is in both.
- `tools/driver.sh` installs every mod of the repository, and is shared with the other two. Advance Dex's drivers must pass with `adv_debug` there; its own run with the three mods, passing the other two as folders.
- The README names it only in the part for developers.

## Pull requests

| # | Part | What |
| --- | --- | --- |
| 1 | Frame | Mod skeleton, START row, list and number pages, backup, Warp, Heal, Switches, the release tooling |
| 2 | Party and bag | Party, Items, Money and coins |
| 3 | Story | Story and Clock |
| 4 | Battle | Bosses, Trainers, Wild, the team view, copy a trainer's team |
| 5 | Advance Dex | Its page and the exports it needs |
| 6 | Advance Moves | Its page and the exports it needs |
| 7 | Advance Challenge | Its page and the exports it needs; closing |
| 8 | Advance Day | Its page (pull request 8 of day-night-plan.md) |

Order: 1 first. Then 2, 3, 4 and 5 in parallel. 6 and 7 after 4, because they start battles.

Each one sends gpicart pictures of its screens and a test zip before the merge. Functions stay under about 40 lines, one job each.

## Tests

- Unit tests per module, against `.upstream/`.
- A driver per pull request, on the five games: it opens the page with the pad, changes something and reads it back from the session.
- Party: over every nature, ability slot and shiny, that changing one leaves the others and the gender as they were.
- Battle: after a win and a loss, that the party, bag, money and flags are as before.
- Saving after a change and loading again keeps it.

## Not checked yet

The engine calls behind each page were read, not run:

- Landing on a map in the middle of its story may start a script. PR 1 tries every map of the five games.
- Whether a move's animation can be played outside a battle. If not, PR 6 uses a battle that ends by itself, as written above.
- How much of the AI's thinking `Ai.chooseAction` gives. PR 7 starts there.

## Out of this plan

Playing the story up to a point, editing the PC boxes, and options for players: this mod is not for them.
