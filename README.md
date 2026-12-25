# Advance Dex

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The whole Pokedex in one save, without trades, for the Gen 3 games (Ruby, Sapphire, Emerald, FireRed, LeafGreen): trade evolutions without a trade, wild Pokemon of the other versions or of every region, a DexNav, shiny odds, and a Pokedex that knows all of it.

It needs gen1recomp 0.4.20 or later, and works beside [Advance Moves](https://github.com/gpicart/adv-moves) and [Advance Challenge](https://github.com/gpicart/adv-challenge). The plan is [docs/dev/dex-plan.md](docs/dev/dex-plan.md); how to work on it, [CONTRIBUTING.md](CONTRIBUTING.md).

## Its parts

Advance Dex is a pack: it has no code of its own and asks for five mods of this repository. Each of them also works alone, and its page has all the details:

| Mod | What it does | Options |
| --- | --- | --- |
| [Advance Wild](https://github.com/gpicart/adv-dex/blob/main/adv_wild/README.md) (`adv_wild`) | The Pokemon your version lacks, in the wild: those of its region or of all of them, by day and by night, and every legendary | WILD, TIME OF DAY |
| [Advance DexNav](https://github.com/gpicart/adv-dex/blob/main/adv_dexnav/README.md) (`adv_dexnav`) | What lives on the map you are on, a call to battle one, and a chain that makes the next one better | DEXNAV, DEXNAV CALL, DEXNAV CHAIN |
| [Advance Pokedex](https://github.com/gpicart/adv-dex/blob/main/adv_pokedex/README.md) (`adv_pokedex`) | A new Pokedex that says how to get each Pokemon in your save, with two more looks to win | DEX STYLE |
| [Advance Evolutions](https://github.com/gpicart/adv-dex/blob/main/adv_evos/README.md) (`adv_evos`) | Trade evolutions by level or with an item, and those items on sale | TRADE EVOS |
| [Advance Shiny](https://github.com/gpicart/adv-dex/blob/main/adv_shiny/README.md) (`adv_shiny`) | One more shiny roll for every Pokemon created for you | SHINY ODDS |

To install one of them alone, take its zip and leave the pack out.

## Installing

- **By hand**: download `adv_dex-<version>.zip` from the [latest Release](https://github.com/gpicart/adv-dex/releases/latest) and drop it on gen1recomp's launcher. The launcher opens a window with the five mods missing; press **Pull All Available** and leave it open until the downloads finish.
- **From the mod index**: install the pack, then press **Check dependencies** on it in the mod manager, and **Pull All Available**. After an install from the index that window does not open by itself.

Switching one of the five off is fine: the others go on, and the launcher marks the pack as missing it. Removing the pack leaves the five installed.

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

Other mods read them with `mod.find(id).exports.option(key)`: `wild` and `timeOfDay` from `adv_wild`, `tradeEvos` from `adv_evos`, `shinyOdds` from `adv_shiny`, `dexnav`, `dexnavCall` and `dexnavChain` from `adv_dexnav`, and `dexStyle` from `adv_pokedex`. `shinyOdds` answers `"game"` or the one in how many: `"512"`, `"1"` for ALWAYS.

## With other mods

- **Advance Day**: gives TIME OF DAY its clock, the only one FireRed and LeafGreen have.
- **Advance Challenge**: WILD SCALING raises WILD's guests like the map's own Pokemon, and a chain's egg move and IVs stay on the raised one. DexNav and WHERE show the levels before the raise.
- **Advance Moves**: the Pokedex's MOVES tab, types and filters use its learnsets, its moves and the Fairy type.

- **[A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea)**, Kanto and Hoenn in one game: each region has its own guests, legendaries and Pokedex, and what lives in the other is left to it. [Advance Wild](https://github.com/gpicart/adv-dex/blob/main/adv_wild/README.md#kanto-and-hoenn-in-one-game) says who is where.

None of them is needed.

## What the license does not cover

The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of these mods. This repository holds no ROM and nothing extracted from one; the player supplies their own.

## Credits

Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author.

## License

GPLv3 with gen1recomp's Additional Terms; see [LICENSE.md](LICENSE.md).
