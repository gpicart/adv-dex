# Advance Dex as a pack of five mods: plan

When this was written adv_dex was one mod. This plan splits it into five that install, switch on and off and work alone, and leaves **Advance Dex** as the pack that brings the five at once. Nothing the player sees with the five installed changes.

It is done before 1.0.0, while there are no saves of other people to look after.

Status: done, the five PRs. After the first public Release, the owner still has to install the pack once from the launcher ("Tests").

## The mods

All in this repository, one version, one Release with a zip each.

| Mod (id) | What it has | Options |
| --- | --- | --- |
| Advance Wild (`adv_wild`) | Guests, the hour, the legendaries and their tickets, the National Pokedex from the start, the game's own AREA page | WILD, TIME OF DAY |
| Advance DexNav (`adv_dexnav`) | The DexNav, its call and its chain, PokeNav and SELECT | DEXNAV, DEXNAV CALL, DEXNAV CHAIN |
| Advance Pokedex (`adv_pokedex`) | The new Pokedex and its two models | DEX STYLE |
| Advance Shiny (`adv_shiny`) | The extra shiny roll | SHINY ODDS |
| Advance Evolutions (`adv_evos`) | Evolutions without a trade, and their items on sale | TRADE EVOS |
| **Advance Dex** (`adv_dex`) | The pack: no code, it asks for the five | none |

Why these cuts, from the code:

- **Shiny and evolutions** touch nothing else. Only two threads leave them: the chain's extra shiny rolls, and how the Pokedex says a Pokemon evolves.
- **Guests, hours and legendaries stay together.** Guests and hours change the same encounter table in the same roll, and the legendaries follow WILD's value. Apart, neither reaches 386.
- **The DexNav and the Pokedex** only read what the others know. What ties them to each other is drawing code (the brush, the icons, the ways of meeting a Pokemon), and that is shared below.

No finer than this: each mod is another zip and more combinations to test.

## Each one alone

No member needs another. They find each other with `mod.find` when they need an answer, and list each other as optional dependencies, so the load order is right.

| Mod | Without | What happens |
| --- | --- | --- |
| DexNav | Wild | The game's own Pokemon, no guests and no sun or moon |
| DexNav | Shiny | The chain keeps its extra rolls, at the game's odds only |
| Pokedex | Wild | WHERE has the game's own places; National only when the game gives it |
| Pokedex | Evolutions | EVO says "trade", as the game does |
| Pokedex | DexNav | Nothing changes |
| Wild | Evolutions | The trade evolutions still need a trade, so one save does not reach 386. Its README says so |
| Wild | Pokedex | The game's Pokedex, with the guests in AREA, as with DEX STYLE on GAME today |

Order that matters, kept by the optional dependencies: Shiny, then Wild, then the DexNav, so that the chain's bonus is set before the shiny roll, as now.

## The options page

One ADVANCE DEX page for all, with the rows of the mods that are there, always in today's order. Five more pages in OPTIONS would be too many. The first member to load makes the page and the rest add to it; the page's id stays `group.adv_dex`, which adv_day already looks for.

## What they share

Settings, the options page, the DexNav's brush, icons and ways, the event script rows, the shiny personality search and the small engine helpers of `main.lua`: about 700 lines.

- Their source is `shared/`, at the root. `tools/sync_shared.sh` copies to each mod the files it uses, the copies are committed, and a test fails when one differs.
- Not a sixth mod with the common code: installing the DexNav alone would then take two.

What one mod knows and another asks goes through exports, not through shared code:

- `adv_wild`: `option`, `guests()`, `legends()`, the share of guests, and the hour and its marks by map.
- `adv_evos`: `option` and the level of the trade evolutions.
- `adv_shiny`: `option`. It reads `encounter.shinyRolls`, which the chain sets, as now; for a Pokemon that Vivid Worlds shows on the map it asks adv_dexnav's `chainRolls(species)` when it appears (shared/SeenWild.lua).
- `adv_pokedex`: `where(species)`.

## The pack

`adv_dex/` keeps a manifest, a README and a `main.lua` that does nothing. Its five hard dependencies name this repository (`adv_wild@>=<version>#gpicart/adv-dex`), as the Crystal packs do.

Checked against gen1recomp v0.4.20, with made-up manifests and Release:

- The launcher's Dependency Resolver lists the five as missing, from this repository, and picks each one's own zip out of the shared Release. "Pull All Available" brings them in one click.
- It opens by itself when the pack's zip is imported by hand. After an install from the mod index it does not: there the player opens it from the mod's "Check dependencies". The pack's README and index text say so.
- One zip cannot carry several mods: the launcher takes one manifest from each.
- With the pack installed, switching a member off makes the loader report the pack as blocked. The other members still load. To drop one for good, remove the pack and keep the rest.

Before there is a public Release there is nothing to pull from. Test builds are the six zips, to put in the launcher's `imports/mods/` and rescan.

## From today's adv_dex

- The five declare a conflict with `adv_dex@<0.2.0`, so that today's single mod and the new ones never run together. The version goes to 0.2.0 with the split.
- A save keeps its Pokemon, its Pokedex and its items: the NOTEBOOK and the DARK CASE keep their numbers, 900 and 901, and the Pokedex still knows they were won.
- **Not carried over**, since options and marks live under each mod's id: the options go back to their defaults, the legendaries already caught stand on their spots again, and the chain and the SELECT button start over. Only test saves are affected, so there is no conversion.

## Other mods

- adv_challenge and adv_moves do not read adv_dex. The new manifests keep today's order after them.
- adv_day looks only for the options page. The parts of its plan still to come that touch this repository (its PR 8) are written on the split mods.
- adv_debug keeps one Advance Dex page, made of what each installed member offers in `exports.tests`.

## Pull requests

adv_dex keeps working after each one: a part leaves it, and it asks for that part as a dependency until only the pack is left.

| # | What |
| --- | --- |
| 1 | `shared/` with its tool and test, the shared options page, `adv_shiny` and `adv_evos`; adv_debug's page made of several mods |
| 2 | `adv_wild` |
| 3 | `adv_dexnav` |
| 4 | `adv_pokedex`; adv_dex is now the pack |
| 5 | Closing: every combination below, a README for each, the index entries, the release tooling, CHANGELOG, test zips |

In order, one at a time: each takes its part out of the same `main.lua`. `main.lua` is split with it, each mod with its own short one.

Before PR 1, the five ids are looked up in the mod index; a taken one changes here first.

## Tests

- The unit suites and drivers move with their mod and keep passing.
- `tools/combinations.sh`: a new driver, on the five games, with 11 sets of mods: the five together, each one alone, and the five minus one. It opens the options page, a wild battle, the DexNav and the Pokedex where they are, and checks the table of "Each one alone".
- With the five together, the coverage report still ends at 386 of 386 on NATIONAL.
- The pack through the launcher's own code, as gleaming-crystal-mods does (`tests/packs_launcher_test.lua` there).
- After the first public Release, the owner installs the pack once from the launcher: the real download cannot be tested before.

## Out of this plan

New features, and splitting adv_challenge or adv_moves.
