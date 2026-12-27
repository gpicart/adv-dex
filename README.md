# Advance Dex

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Lets you catch all 386 Pokemon in one save, without trading. For Ruby, Sapphire, Emerald, FireRed and LeafGreen.

[Pictures](https://github.com/gpicart/adv-dex/releases/latest/download/advance-dex-pictures.png)

## Features

- Pokemon from the other versions of your region appear in the wild, about one encounter in four. With WILD on NATIONAL they come from every region, and that is how you get to 386.
- All the legendaries can be caught. Some are on the map, and for the event islands a sailor gives you the tickets. If you faint one or run, it stays there.
- Trade evolutions work by level or by using the item. There is a clerk who sells those items.
- A DexNav shows the wild Pokemon of the map you are on, with rates and levels. You can call one, and chaining it gives better IVs, an egg move and more shiny rolls.
- A new Pokedex shows where to find each Pokemon in your save, its stats, evolutions and moves. Two gym leaders give you other designs for it.
- You can change the shiny odds. The default is 1 in 512.
- Some Pokemon appear more at night and others by day.

You can change all of this on the ADVANCE DEX page of OPTIONS. Each save has its own settings.

## New in the Pokedex

These are finished, but the latest Release may not have them yet. The [CHANGELOG](CHANGELOG.md) says which version brings each one.

- WHERE is a map of the region with every place of the Pokemon lit: red on land, blue in the water, orange for gifts, swaps and legendaries.
- The filters have a page of their own: type, first letter, caught or missing, and the order, by name, height or weight.
- SELECT on INFO shows the Pokemon beside you, each at its size.
- Catching a new Pokemon opens its page in this Pokedex.

## The mods

Advance Dex is a pack of five mods. You can also install them one by one. Each page has the details:

| Mod | What it does |
| --- | --- |
| [Advance Wild](https://github.com/gpicart/adv-dex/blob/main/adv_wild/README.md) | Wild Pokemon from other versions, legendaries, and day and night Pokemon |
| [Advance DexNav](https://github.com/gpicart/adv-dex/blob/main/adv_dexnav/README.md) | The DexNav and chaining |
| [Advance Pokedex](https://github.com/gpicart/adv-dex/blob/main/adv_pokedex/README.md) | The new Pokedex and its three designs |
| [Advance Evolutions](https://github.com/gpicart/adv-dex/blob/main/adv_evos/README.md) | Trade evolutions without trading |
| [Advance Shiny](https://github.com/gpicart/adv-dex/blob/main/adv_shiny/README.md) | The shiny odds |

## Installing

You need gen1recomp 0.4.20 or later and your own ROM of the game.

- **By hand**: download `adv_dex-<version>.zip` from the [latest Release](https://github.com/gpicart/adv-dex/releases/latest) and drop it on gen1recomp's launcher. It opens a window with the five mods missing: press **Pull All Available** and leave it open until the downloads finish.
- **From the mod index**: install the pack, press **Check dependencies** on it in the mod manager, then **Pull All Available**.

Want only one part? Download that mod's zip and leave the pack out. Switching one of the five off is fine too: the others go on.

## Works with

These are optional:

- [Advance Moves](https://github.com/gpicart/adv-moves): newer moves. The Pokedex shows them too.
- [Advance Challenge](https://github.com/gpicart/adv-challenge): difficulty options. Its level scaling also works on the added wild Pokemon.
- [Advance Day](https://github.com/gpicart/adv-day): day and night. FireRed and LeafGreen need it for the day and night Pokemon.
- [A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea): Kanto and Hoenn in the same save.

What changed: [CHANGELOG.md](CHANGELOG.md). How to work on it: [CONTRIBUTING.md](CONTRIBUTING.md).

## Credits

- Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author.
- [gen1recomp](https://github.com/bryanthaboi/gen1recomp), by BOIS CLUB GAMES, LLC and its contributors: the engine all of this runs on.
- Pokemon belongs to Nintendo, Creatures Inc. and GAME FREAK inc. This is an unofficial fan project, not affiliated with them or with BOIS CLUB GAMES.

## What the license does not cover

The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of these mods. This repository holds no ROM and nothing extracted from one; the player supplies their own.

## License

GPLv3 with gen1recomp's Additional Terms; see [LICENSE.md](LICENSE.md).
