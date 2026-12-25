# Advance Dex

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The whole Pokedex in one save, without trades, for the Gen 3 games (Ruby, Sapphire, Emerald, FireRed, LeafGreen): trade evolutions without a trade, wild Pokemon of the other versions or of every region, a DexNav, shiny odds, and a Pokedex that knows all of it.

It needs gen1recomp 0.4.20 or later, and works beside [Advance Moves](https://github.com/gpicart/adv-moves) and [Advance Challenge](https://github.com/gpicart/adv-challenge). The plan is [docs/dev/dex-plan.md](docs/dev/dex-plan.md); how to work on it, [CONTRIBUTING.md](CONTRIBUTING.md).

## Its parts

Advance Dex asks for four mods of this repository. Each of them also works alone, and its page has all the details:

| Mod | What it does | Options |
| --- | --- | --- |
| [Advance Wild](https://github.com/gpicart/adv-dex/blob/main/adv_wild/README.md) (`adv_wild`) | The Pokemon your version lacks, in the wild: those of its region or of all of them, by day and by night, and every legendary | WILD, TIME OF DAY |
| [Advance DexNav](https://github.com/gpicart/adv-dex/blob/main/adv_dexnav/README.md) (`adv_dexnav`) | What lives on the map you are on, a call to battle one, and a chain that makes the next one better | DEXNAV, DEXNAV CALL, DEXNAV CHAIN |
| [Advance Evolutions](https://github.com/gpicart/adv-dex/blob/main/adv_evos/README.md) (`adv_evos`) | Trade evolutions by level or with an item, and those items on sale | TRADE EVOS |
| [Advance Shiny](https://github.com/gpicart/adv-dex/blob/main/adv_shiny/README.md) (`adv_shiny`) | One more shiny roll for every Pokemon created for you | SHINY ODDS |

The new Pokedex, below, is Advance Dex's own.

The launcher finds the four when you install Advance Dex; if it says they are missing, "Check dependencies" brings them.

## Options

OPTIONS has an ADVANCE DEX page, after BATTLE OPTIONS. Its values belong to the save: each playthrough keeps its own. Set before a new game (from the title screen's OPTIONS), they go with that new game.

| Option | Values | Default |
| --- | --- | --- |
| WILD | GAME / REGION / NATIONAL | REGION |
| TIME OF DAY | OFF / ON | ON |
| TRADE EVOS | OFF / ON | ON |
| SHINY ODDS | GAME, 1/4096, 1/2048 ... 1/2, ALWAYS | 1/512 |
| DEXNAV | OFF / ON | ON |
| DEXNAV CALL | OFF / ON | ON |
| DEXNAV CHAIN | OFF / ON | ON |
| DEX STYLE | GAME / DEVICE / NOTEBOOK / DARK (the last two once won) | DEVICE |

Other mods read them with `mod.find(id).exports.option(key)`: `wild` and `timeOfDay` from `adv_wild`, `tradeEvos` from `adv_evos`, `shinyOdds` from `adv_shiny`, `dexnav`, `dexnavCall` and `dexnavChain` from `adv_dexnav`, and `dexStyle` from `adv_dex`. `shinyOdds` answers `"game"` or the one in how many: `"512"`, `"1"` for ALWAYS.

## Pokedex

With DEX STYLE on DEVICE the Pokedex is a new one, in the colour of the game you play. GAME leaves the game's own, and so is the entry of a new catch in both.

It opens closed, with its list on the cover: 32 miniatures at a time, the ones you have never seen as grey shapes and the caught ones with a ball. A swipes the cover away and shows the entry of the one under the cursor; B brings it back.

**START** opens the filters: all, seen, caught or missing; the type; the first letter; and, once you have the National Pokedex, which of the two is on the cover (in Ruby, Sapphire and Emerald, L and R too). SELECT clears them. The type and the letter leave the unseen ones out.

**SELECT** opens the game's own Pokedex, with its habitats, orders and search; inside an entry, the game's own entry of that Pokemon. B comes back.

| Tab | What it says |
| --- | --- |
| INFO | Category, height, weight, abilities and the game's text |
| WHERE | How to get it in this save: each place with the way, the levels and how often it appears, and gifts, Eggs, legendaries, tickets, swaps, prizes and who it evolves from |
| STATS | Base stats, catch rate, gender and egg groups |
| EVO | The whole family and how each one evolves, TRADE EVOS counted in |
| MOVES | What it learns by level, with type and power |

- Left and right turn the tabs, up and down go to the next Pokemon you have seen, A shows the next page of a long tab (or plays the cry), B goes back to the cover and SELECT opens the game's own entry, with its AREA, CRY and SIZE.
- What WILD put in the game is in orange. A place with several floors is one row, with its best floor's share.
- INFO, STATS and MOVES wait until you catch it; WHERE and EVO help from the moment you see it.

Other mods get a species' rows from `exports.where(species)`.

### Other models

The gym leader of your fourth badge, whoever it is, gives you a key item, the **NOTEBOOK**. Use it and the Pokedex becomes a field notebook, with photos of the Pokemon where they live; use it again to go back. The leader of your eighth badge gives you the **DARK CASE**: a dark Pokedex in the colours of each Pokemon's types, with its picture twice the size; there, A on INFO shows and hides the game's text. Everything else works the same, and DEX STYLE has each one from then on. If your bag was full, or your save already had the badges, the professor has them in the lab, and the Pokedex says so when you open it.

## With other mods

- **Advance Day**: gives TIME OF DAY its clock, the only one FireRed and LeafGreen have.
- **Advance Challenge**: WILD SCALING raises WILD's guests like the map's own Pokemon, and a chain's egg move and IVs stay on the raised one. DexNav and WHERE show the levels before the raise.
- **Advance Moves**: the entry's MOVES tab, the types and the filters use its learnsets, its moves and the Fairy type.

Neither is needed.

## What the license does not cover

The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of these mods. This repository holds no ROM and nothing extracted from one; the player supplies their own.

## License

GPLv3 with gen1recomp's Additional Terms; see [LICENSE.md](LICENSE.md).
