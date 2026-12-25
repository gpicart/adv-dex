# Advance Dex

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The whole Pokedex in one save, without trades, for the Gen 3 games (Ruby, Sapphire, Emerald, FireRed, LeafGreen): trade evolutions without a trade, wild Pokemon of the other versions or of every region, a DexNav, shiny odds, and a Pokedex that knows all of it.

It needs gen1recomp 0.4.20 or later, and works beside [Advance Moves](https://github.com/gpicart/adv-moves) and [Advance Challenge](https://github.com/gpicart/adv-challenge). The plan is [docs/dev/dex-plan.md](docs/dev/dex-plan.md); how to work on it, [CONTRIBUTING.md](CONTRIBUTING.md).

## Its parts

Advance Dex asks for two mods of this repository, and each of them also works alone:

- [Advance Evolutions](https://github.com/gpicart/adv-dex/blob/main/adv_evos/README.md) (`adv_evos`): TRADE EVOS.
- [Advance Shiny](https://github.com/gpicart/adv-dex/blob/main/adv_shiny/README.md) (`adv_shiny`): SHINY ODDS.

The launcher finds them when you install Advance Dex; if it says they are missing, "Check dependencies" brings them.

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

Other mods read them with `mod.find(id).exports.option(key)`: `tradeEvos` from `adv_evos`, `shinyOdds` from `adv_shiny`, and `wild`, `timeOfDay`, `dexnav`, `dexnavCall`, `dexnavChain` and `dexStyle` from `adv_dex`. `shinyOdds` answers `"game"` or the one in how many: `"512"`, `"1"` for ALWAYS.

## Wild Pokemon

With WILD on REGION, one save meets what every version of its region has: Ruby, Sapphire and Emerald together, or FireRed and LeafGreen together.

- A species that lives on a map in another version of the game is a **guest** there. One encounter in four is a guest, the rest are the game's own; it is the same in grass, caves, water, rocks and with each rod. No species leaves a map.
- Guests come at the levels of that version, and the ones that are common there are common here.
- The Pokemon you did not choose show up around the middle of the game, one encounter in forty on their map (the Safari Zone's, about one in 27 with the Super Rod):

| Region | Where |
| --- | --- |
| Hoenn | Torchic on Route 117, Mudkip on Route 118, Treecko on Route 119, Lileep and Anorith in Route 111's desert |
| Kanto | Squirtle on Route 13, Bulbasaur on Route 14, Hitmonlee on Route 16, Charmander on Route 17, Hitmonchan on Route 18, Omanyte (centre) and Kabuto (east) in the Safari Zone's water with the Super Rod |

- Ruby and Sapphire's Safari Zone also has the Pokemon of the areas Emerald opened there.
- The Pokedex's AREA page shows the guests' places too.

NATIONAL adds the species of the other regions to the same quarter of the encounters, by habitat and level, from the first route on. One save reaches the 386 in the five games, with the legendaries below. The other regions' starters and fossils are rare, on maps of the second to the sixth badge, and in Kanto Johto's and Hoenn's species no longer wait for the Sevii Islands. The Pokedex is the National one from the start, and FireRed and LeafGreen no longer stop evolutions into species over 151. The game's own National Dex flag is not touched, so the story goes as always.

GAME leaves the game's tables alone, and a change of the option counts from the next encounter. Other mods get every map's tables with the guests from `exports.guests()`: `["group:number"] = {land = slots, water = slots, rocks = slots, fishing = slots}`.

## Time of day

With TIME OF DAY on, on towns, routes and the sea some Pokemon come out more at night (from 20:00 to 4:00) and others by day. It works with any WILD, GAME too.

- **Night**: Rattata, Oddish, Meowth, Zubat, Tentacool, Hoothoot, Murkrow, Houndour, Poochyena, Seedot, Shuppet and others. **Day**: Pidgey, Spearow, Bellsprout, Ponyta, Sentret, Ledyba, Wurmple, Taillow, Wingull, Lotad and others. The whole list, by family, is in [adv_dex/src/Hours.lua](adv_dex/src/Hours.lua); the rest come at any hour.
- At the wrong hour a species comes half as often, and those of the right hour on that map take its place, up to three times what they had. None ever disappears.
- Grass, surfing and the three rods. Not caves, buildings, Rock Smash, roaming Pokemon, outbreaks, Feebas's tiles or legendaries.
- The hour is Advance Day's when it is installed; without it, the game's own clock in Ruby, Sapphire and Emerald. FireRed and LeafGreen have none: there the row says NO CLOCK and nothing changes.
- The DexNav marks them with a sun or a moon and shows the shares of the hour, with the hour's own mark in its header. The Pokedex's WHERE tab shows both shares, by day and at night; as a notebook or in the dark case, the better one.

## Legendaries

With WILD on REGION or NATIONAL. Only a catch takes one away: faint it, run or lose, and it is still there. The ones the game already has stay where they were.

### Ruby, Sapphire and Emerald

After the League a sailor in Lilycove's harbour hands over the ferry's event tickets, one each time you talk to him:

| Ticket | Island | Who is there | Games | WILD |
| --- | --- | --- | --- | --- |
| Eon Ticket | Southern Island | The Latias or Latios you lack | All three | REGION, NATIONAL |
| Aurora Ticket | Birth Island | Deoxys | Emerald | REGION, NATIONAL |
| Mystic Ticket | Navel Rock | Lugia and Ho-Oh | Emerald | NATIONAL |
| Old Sea Map | Faraway Island | Mew | Emerald | NATIONAL |

The rest stand on the map:

| Pokemon | Level | Where | Games | WILD | From |
| --- | --- | --- | --- | --- | --- |
| Jirachi | 30 | Mossdeep City, the hill by the Space Center | All three | REGION, NATIONAL | League |
| Kyogre (Ruby), Groudon (Sapphire) | 45 | Seafloor Cavern, last room | Ruby, Sapphire | REGION, NATIONAL | League |
| Deoxys | 30 | Meteor Falls B1F | Ruby, Sapphire | REGION, NATIONAL | League |
| Articuno | 45 | Shoal Cave, ice room (low tide) | All three | NATIONAL | 8 badges |
| Zapdos | 45 | New Mauville, by the generator | All three | NATIONAL | 8 badges |
| Moltres | 45 | Fiery Path | All three | NATIONAL | 8 badges |
| Raikou | 45 | Route 118 | All three | NATIONAL | 8 badges |
| Entei | 45 | Mt. Chimney | All three | NATIONAL | 8 badges |
| Suicune | 45 | Route 120, the ponds | All three | NATIONAL | 8 badges |
| Mewtwo | 70 | Victory Road B2F | All three | NATIONAL | League |
| Celebi | 30 | Petalburg Woods, the part behind Cut | All three | NATIONAL | League |
| Mew | 30 | Route 119, tall grass | Ruby, Sapphire | NATIONAL | League |
| Lugia | 70 | Shoal Cave, inner room (low tide) | Ruby, Sapphire | NATIONAL | League |
| Ho-Oh | 70 | Mt. Pyre, the summit | Ruby, Sapphire | NATIONAL | League |

### FireRed and LeafGreen

After the League, with WILD on NATIONAL, a sailor on Vermilion's pier hands over the Mystic Ticket (Navel Rock: Lugia and Ho-Oh) and the Aurora Ticket (Birth Island: Deoxys). The ferry also asks for the Rainbow Pass, as it does for the islands from Four on.

| Pokemon | Level | Where | WILD | From |
| --- | --- | --- | --- | --- |
| Mew | 30 | Pokemon Mansion B1F | REGION, NATIONAL | League |
| Regirock | 45 | Rock Tunnel B1F | NATIONAL | 8 badges |
| Regice | 45 | Seafoam Islands B3F | NATIONAL | 8 badges |
| Registeel | 45 | Power Plant | NATIONAL | 8 badges |
| Latias | 45 | One Island, Treasure Beach | NATIONAL | 8 badges |
| Latios | 45 | Two Island, Cape Brink | NATIONAL | 8 badges |
| Celebi | 30 | Viridian Forest | NATIONAL | League |
| Jirachi | 30 | Mt. Moon B2F | NATIONAL | League |
| Groudon | 45 | Mt. Ember, the Ruby's room | NATIONAL | League |
| Kyogre | 45 | Dotted Hole, the Sapphire's room | NATIONAL | League |
| Rayquaza | 70 | Seven Island, Sevault Canyon | NATIONAL | League |

Raikou, Entei and Suicune roam one after the other, on REGION and NATIONAL: the game lets loose the one that goes with your starter, and when you catch it the next comes out. One that fainted roams again.

The Pokedex's AREA page shows the spots of the tables. A change of WILD counts from the next map.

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

## DexNav

With DEXNAV on, the START menu has a DEXNAV row once you have the Pokedex. It opens on the wild Pokemon of the map you are standing on. In Hoenn the row moves into the PokeNav's menu, above SWITCH OFF, as soon as you are given one.

**On SELECT**: SELECT inside the DexNav assigns it to that button, and its SELECT mark lights up green; from then on SELECT on the map opens it. The button holds one thing, as in the game: the DexNav takes the registered item's place, registering an item takes it back, and SELECT inside the DexNav frees the button.

- A line for each way of meeting them: grass, cave or inside a building, SURF, ROCK SMASH and the three rods. The likeliest come first; the ones you have never seen are grey shapes, the caught ones carry a ball, and WILD's guests an orange corner.
- At the foot, the one under the cursor: its levels and how often it appears that way, guests counted in.
- A opens its card, with every way of meeting it on that map. Left and right go to the next one.

It lists what the map's tables give: not Feebas's own tiles, outbreaks, roaming Pokemon or the legendaries that stand on the map.

**DEXNAV CALL**: A on the card starts a battle with that Pokemon, at one of the levels shown, as often as you like. You have to be where it is met, and the card's foot says what is missing: on foot for the grass, caves and buildings, surfing for the water, facing the water with that rod in the bag, or facing a rock with Rock Smash and its badge.

**DEXNAV CHAIN**: beat or catch the same species again and again on one map, called or not, and the next one is better. Running away, losing, another species or leaving the map ends the chain; the card shows it.

| Chain | The next one has |
| --- | --- |
| 5 | one IV of 31 |
| 10 | two IVs of 31 |
| 20 | three IVs of 31 and one of its egg moves |
| every 10 | one more shiny roll, at the game's odds and at SHINY ODDS', up to seven more |

## Trade evolutions

With TRADE EVOS on ON:

| Pokemon | How it evolves |
| --- | --- |
| Kadabra, Machoke, Graveler, Haunter | At level 37 |
| Poliwhirl, Slowpoke | King's Rock, used from the bag like a stone |
| Onix, Scyther | Metal Coat |
| Seadra | Dragon Scale |
| Porygon | Up-Grade |
| Clamperl | Deep Sea Tooth (Huntail) or Deep Sea Scale (Gorebyss) |
| Eevee, only in FireRed and LeafGreen | Sun Stone (Espeon) or Moon Stone (Umbreon) |
| Feebas, only in FireRed and LeafGreen | At level 37 |

The item is spent. An evolution by level happens on a level up, so one already past 37 evolves on its next. An Everstone stops all of them, and a real trade still works. FireRed and LeafGreen keep their own rule: nothing evolves into a species over 151 before the National Dex, unless WILD is on NATIONAL.

The clerk who sells the vitamins (Lilycove Department Store 3F, Celadon Department Store 5F) also sells the items: King's Rock, Metal Coat, Dragon Scale, Up-Grade, Deep Sea Tooth, Deep Sea Scale and the evolution stones, at the game's prices. The Moon Stone, which has none, costs what the others do.

## Shiny odds

SHINY ODDS is one more roll, on top of the game's 1 in 8192, made once when a Pokemon is created for you: every wild and scripted battle, roaming Pokemon (rolled when they start to roam), gifts, starters, prizes, fossils and Eggs. GAME turns it off.

A Pokemon it makes shiny is shiny for good, also in the PC and without the mod. Its nature, gender, ability and Unown letter are the ones the game drew. Left alone: trades, the Battle Frontier, trainers' Pokemon, the first battle and the catching lessons.

## With other mods

- **Advance Day**: gives TIME OF DAY its clock, the only one FireRed and LeafGreen have.
- **Advance Challenge**: WILD SCALING raises WILD's guests like the map's own Pokemon, and a chain's egg move and IVs stay on the raised one. DexNav and WHERE show the levels before the raise.
- **Advance Moves**: the entry's MOVES tab, the types and the filters use its learnsets, its moves and the Fairy type.

Neither is needed.

## What the license does not cover

The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of these mods. This repository holds no ROM and nothing extracted from one; the player supplies their own.

## License

GPLv3 with gen1recomp's Additional Terms; see [LICENSE.md](LICENSE.md).
