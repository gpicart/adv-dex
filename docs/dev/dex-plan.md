# adv_dex: plan

One mod for the Gen 3 games on gen1recomp (Ruby, Sapphire, Emerald, FireRed, LeafGreen) so that the whole Pokedex can be completed in one save, without trades: trade evolutions without a trade, wild Pokemon of the other versions or of every region, a DexNav, shiny odds, and a Pokedex that knows all of it.

It lives in `gpicart/adv-dex`, as `adv_dex/` at the root, with the same layout and harness as adv-challenge (api 3, `"games": ["gen3"]`, `engine_internals`, gen1recomp v0.4.20). It is new code: the Crystal mods (gleaming_wild, gleaming_dexnav, gleaming_shiny, gleaming_dex) bring the rules, not the code.

Status: approved 2026-12-24.

The split into five mods and a pack is in [split-plan.md](split-plan.md).

## How much is missing

Measured on the five ROMs. Approximate: wild, gifts, static battles, in-game trades, breeding and evolutions in one save; Pokemon given out at events are not counted.

| Game | One save, no trades | With trade evolutions | The region's versions combined, with the choices |
| --- | --- | --- | --- |
| Ruby, Sapphire | 178 | 184 | 242 |
| Emerald | 214 | 220 | 242 |
| FireRed, LeafGreen | 170, 171 | 179, 180 | 212 |

Up to 386, about 76 families are missing in Hoenn and 97 in Kanto. A test counts this again from the mod's own tables (see Tests).

## Decisions taken in the brainstorm

- NATIONAL works from the start of the game, not after the League.
- "Guests" (species the mod adds to a map) are 1 encounter in 4; the other 3 are the game's own, at their own odds. One number, easy to change.
- The starters and fossils the player did not choose can be caught around the middle of the game, in time to join the team.
- Legendaries come after the League: the event islands the game already has, through their tickets, and a fixed spot for those with no island.
- Mew in Kanto and Jirachi in Hoenn are in REGION too: without them the regional Pokedex cannot be completed.
- The Pokedex's new entry screen is decided later, with a mock-up and its cost in hand.

## Options

An ADVANCE DEX page in OPTIONS. Values belong to the save.

| Row | Values | Default |
| --- | --- | --- |
| WILD | GAME / REGION / NATIONAL | REGION |
| TRADE EVOS | OFF / ON | ON |
| SHINY ODDS | GAME, 1/4096, 1/2048 ... 1/2, ALWAYS | 1/512, as on Crystal |
| DEXNAV | OFF / ON | ON |
| DEXNAV CALL, DEXNAV CHAIN | OFF / ON | ON |

adv_challenge is getting a REGIONAL/NATIONAL row for trainers' teams. That is why this row is called WILD: the two are independent.

## Evolutions

- Kadabra, Machoke, Graveler and Haunter evolve at level 37 (as on Crystal, and as adv_challenge's scaling does).
- An evolution by trade with an item: the item is used from the bag like a stone, and is spent. A real trade still works.
- FireRed and LeafGreen have no clock and no Pokeblocks, so Eevee never becomes Espeon or Umbreon there, nor Feebas Milotic. TRADE EVOS gives them a way of their own: Sun Stone and Moon Stone for Eevee, level 37 for Feebas (gpicart confirms in the PR).
- FireRed and LeafGreen stop evolutions into species over 151 until the National Dex. NATIONAL lifts that.
- Every evolution item and stone is sold at the region's department store, by the vitamins' clerk (src/EvoShop.lua).
- Where: a wrap of `Evolution.targetSpecies`, and of `ItemsData.fieldUseKind` for the bag (src/TradeEvos.lua); `Evolution.nationalAllows` for the gate.

## Wild Pokemon

- Each map keeps its table. The mod has a guest table per map, same areas (grass, water, rocks, rods) and same slots.
- On each encounter, 1 time in 4 the guest table is put in place of the map's before the game rolls. So the slots' odds, Repel and the abilities that change encounters work as always. The encounter rate stays the game's.
- Left alone: roamers, Ruby/Sapphire/Emerald's outbreaks, Feebas's tiles, the Battle Frontier, tutorials.
- **REGION** guests: the other versions' own slots on that same map, plus the choices (below). Safari Zone included.
- **NATIONAL** guests: REGION's, plus the species of the other regions, placed by hand by habitat and by the levels of the map: common early ones on the first routes, pseudo-legendaries on late maps.
- **Choices**: the starters and fossils not chosen (and the Hitmons in Kanto) on maps that open between the 4th and 5th badge, not fully evolved, at that map's levels, in a 10% guest slot: about 1 encounter in 40.
- adv_challenge's WILD SCALING acts after this, on the Pokemon that came out.
- National Dex: with NATIONAL the Pokedex lists every species from the start. The game's own flag is not set, because the story scripts read it; only the Pokedex and the evolution gate see it. adv_challenge must keep reading the real flag for its trainers.
- The Pokedex AREA page shows the mixed tables from the first PR on.

## Legendaries

After the League, except the birds and the beasts in Hoenn and the Regis, Latias and Latios in Kanto: with eight badges, at level 45, so they can join the team for it (gpicart, 2026-12-24).

- Someone in the harbour city hands over the event tickets, one by one. Emerald: Southern Island, Navel Rock, Birth Island, Faraway Island. FireRed/LeafGreen: Navel Rock, Birth Island. Ruby/Sapphire: Southern Island.
- Those with no island in that game get a fixed spot on the map. Only a catch removes one; fainted or fled, it comes back.
- The roaming ones not chosen: Hoenn's Latias or Latios is on Southern Island, by the Eon Ticket; Kanto's two beasts come out after the first one is caught.
- The spots are in src/legends/, the people and scripts in src/Legends.lua and src/Tickets.lua, Kanto's beasts in src/Beasts.lua.
- The list of spots, with a picture of each, goes to gpicart before coding.

## Shiny

- Every place where a Pokemon is made for the player: wild, static battles, roamers, gifts, the starter, prizes, fossils, Eggs. In-game trades and the scripted ones stay as they are.
- It is one more roll on top of the game's 1 in 8192, made once, when the Pokemon is created.
- In Gen 3 shiny comes from the personality value and the trainer's ID. The mod looks for a shiny personality with the same nature, gender, ability and Unown letter; IVs do not change. So it stays shiny in the PC, in a link and without the mod.
- Not `shiny.roll`: the engine calls it on every draw, so a roll there would flicker.

## DexNav

Crystal's design on a 240x160 screen, one for the five games:

- A START row once the player has the Pokedex. The area: a line per way of meeting Pokemon, icons, seen and caught, shares and levels, guests included.
- A card per species, with **Call**: a battle with it, facing the right terrain or with the right rod.
- Chain on the same species: perfect IVs, an egg move, more shiny rolls.
- Mock-up to gpicart before coding.

## Pokedex

- Must have, in any case: AREA with the new places, and a way to read shares, levels and method per map, and how each species evolves.
- The proposal is one new entry screen for the five games (Info, Area, Stats, Evolution, Moves; adv_moves' page when installed), with the list left as the game's. The engine has three different Pokedex screens, and Ruby/Sapphire's has almost no room for more tabs.
- PR 11 is a mock-up plus the cost of both ways. gpicart picks there.

## Pull requests

| # | Part | What |
| --- | --- | --- |
| 1 | Base | Harness, mod skeleton, OPTIONS page (picture first), mod save |
| 2 | Evolutions | TRADE EVOS, items like stones, Eevee and Feebas in Kanto |
| 3 | Shiny | SHINY ODDS in every place |
| 4 | Wild | The guest mechanism, REGION tables for the five games, choices, AREA page, coverage report |
| 5 | Wild | NATIONAL tables for Hoenn, National Dex reads, evolution items on sale (table to gpicart first) |
| 6 | Wild | NATIONAL tables for Kanto (table to gpicart first) |
| 7 | Legendaries | Hoenn: tickets and spots (pictures first) |
| 8 | Legendaries | Kanto: tickets and spots (pictures first) |
| 9 | DexNav | Area and card (mock-up first) |
| 10 | DexNav | Call and chain |
| 11 | Pokedex | Mock-up and cost, then gpicart's pick; may take two pull requests |
| 12 | Pokedex | The other two models as key items (gpicart, 2026-12-24): the notebook, given by the leader of the fourth badge |
| 13 | Pokedex | The dark model, given by the leader of the eighth badge, and the release tooling |
| 14 | Closing | The version, once gpicart asks for the release |

Order: 1 first. Then 2, 3 and 4 in parallel. 5 and 6 after 4; 7 after 5, 8 after 6; 9 after 4 and 10 after 9 and 3; 11 after 4, 12 and 13 after 11; 14 last.

Functions stay under about 40 lines, one job each.

## Tests

- Unit tests per module, against `.upstream/`.
- **Coverage report**: per game and WILD value, every species that cannot be obtained in one save. REGION must reach its regional Pokedex, NATIONAL 386 of 386. It is checked from PR 4 on, and at the end it must be empty.
- Drivers on the five games for every PR that touches tables or screens.
- Shiny: over many rolls, the odds, and that nature, gender, ability and IVs do not change.

## Not checked yet

- That Kanto's event islands can be played from start to end in the engine; PR 8 starts by playing them. Hoenn's can (PR 7).
- Beside `national_dex_gen3` (1025 species) and `gen3_dex` (the list as a grid), other authors' mods: PR 12 checks both, or declares the conflict.

## Out of this plan

Shiny Pokemon for trainers (Crystal's SHINY TRAINERS), following Pokemon, species after Gen 3, PC boxes.
