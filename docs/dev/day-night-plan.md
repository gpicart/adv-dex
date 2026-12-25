# Day and night: plan

Morning, day, evening and night for the Gen 3 games on gen1recomp (Ruby, Sapphire, Emerald, FireRed, LeafGreen), and wild Pokemon that follow them.

Two parts that work alone and know each other:

- **adv_day** (Advance Day), a new mod in its own repository, `gpicart/adv-day`, with this repository's layout and harness (api 3, `"games": ["gen3"]`, `engine_internals`, gen1recomp v0.4.20): the clock, the colours, the lights, the bed, and Eevee's evolutions by the hour.
- **adv_dex**, here: which wild Pokemon come out at each hour, in the tables, the DexNav and the Pokedex.

Status: the design was approved by gpicart on 2026-12-24; the plan on 2026-12-25. All done; adv-day's copy of this plan is the one kept up to date.

## Decisions taken in the brainstorm

- Two mods, not one: a player may want the night without touching the wild Pokemon, or the other way round.
- The clock is Crystal's (gleaming_clock): a day lasts 72 minutes of play, and that can be changed.
- In Hoenn, berries, tides and daily events stay on the game's own clock. On the short day berries would grow 20 times faster while playing.
- Night changes how often a species comes. None disappears at any hour.
- Window lights are the largest piece of work, Kanto's above all, and come last.

## The parts of the day

| Part | Hours | With 72 minutes a day |
| --- | --- | --- |
| Morning | 4:00 to 10:00 | 18 min |
| Day | 10:00 to 18:00 | 24 min |
| Evening | 18:00 to 20:00 | 6 min |
| Night | 20:00 to 4:00 | 24 min |

For the wild Pokemon and for Eevee there are two halves: **night**, and the rest.

## The clock (adv_day)

An ADVANCE DAY page in OPTIONS, values per save, like the other Advance mods.

| Row | Values | Default |
| --- | --- | --- |
| DAY LENGTH | 24 MIN / 72 MIN / 3 H / REAL CLOCK | 72 MIN |
| COLORS | OFF / ON | ON |
| LIGHTS (with its pull request) | OFF / ON | ON |

- The clock is kept in the save (`mod.save`) and moves only while the save is played: map, menus and battles. It counts real time, so the game's speed does not shorten the days. The rules come from gleaming_clock's GameClock.lua; the code is new.
- REAL CLOCK is the game's own clock in Hoenn (`Rtc.calcLocalTime`, the one set on the wall clock) and the computer's in FireRed and LeafGreen, which have none (`Rtc.enabled` is false).
- The game's clock (`Rtc`) is never written. Berries, tides, the lottery, outbreaks and the other daily events read it as always.
- **What this costs:** in Hoenn, with any length but REAL CLOCK, the wall clock in the player's room and the sky show different hours. The wall clock goes on telling the hour that berries and tides follow. The hour of the sky is shown on the START menu (picture first).
- A new save starts at 10:00. A save from before the mod starts at the hour of REAL CLOCK.

For other mods, `mod.find("adv_day").exports`:

| Export | Answers |
| --- | --- |
| `hour()`, `minute()` | The hour of the sky; nil with no game |
| `part()` | `"morning"`, `"day"`, `"evening"` or `"night"` |
| `isNight()` | Whether it is night |
| `length()` | 24, 72, 180 or `"real"` |

## The colours (adv_day)

- A tint over the map, drawn right after the engine's weather (a wrap of `FieldWeather.draw`), so text boxes and menus keep their colours. The mock-up was made this way on FireRed and Emerald.
- Outdoors only: `Dataset.isOutdoorMapType` of the current map. Caves, buildings and the sea floor do not change.
- In the last half hour of each part the tint moves to the next one little by little.
- It multiplies with rain, fog, ash and the other weather; pull request 2 takes a picture of each weather at night, and night gets lighter where the map cannot be read.
- Battles keep their colours in this plan.

## The lights (adv_day)

- In the evening and at night, windows and doors with people inside, and street lamps, light up.
- The mod ships positions only, never the game's graphics: the tiles that are windows, by tileset. The pixels come from the player's own import when the map loads.
- Hoenn first, then Kanto. [rse-day-night](https://github.com/somekindawizard/rse-day-night) (MIT) already has Hoenn's light maps, baked town by town. Pull request 5 starts by comparing: its data, with credit and its licence, or our own list of tiles. One way for the five games is preferred.

## The bed (adv_day)

A on the bed of the player's room: sleep until morning, day or night, as on Crystal. It does not heal. With REAL CLOCK the bed stays the game's.

## Espeon and Umbreon (adv_day)

- FireRed and LeafGreen: the engine never lets Eevee evolve by friendship there, because it finds no clock. With adv_day it does: Umbreon at night, Espeon the rest of the time. adv_dex's Sun Stone and Moon Stone go on working.
- Hoenn uses the same hours, those of the sky. The game's are noon to midnight and midnight to noon. With REAL CLOCK the game's rule is left alone.
- Where: `Evolution`'s hour, only while it checks an evolution.

## Wild Pokemon by the hour (adv_dex)

A new row on ADVANCE DEX: **TIME OF DAY**, OFF / ON, default ON. It counts with WILD on GAME too, over the game's own Pokemon.

- Every species is of the **night** (Hoothoot, Gastly, Murkrow, Houndour, Zubat, Oddish), of the **day** (Pidgey, Ledyba, Taillow, Sunkern) or of **any hour**, the most common. One list for the five games, by family; it goes to gpicart as a table before coding.
- **At night, one encounter in two** is rolled on a table where the slots of the day's species belong to the night's species of that same map. The rest of the time the same is done to the night's species. So the wrong hour halves a species, and the right one takes what the other left. No species goes past three times its share (gpicart, 2026-12-25): where the only one of the right hour is rare, the others lose less than half.
- It is the way the guests already work (src/Wild.lua): the table is swapped before the game rolls. Repel, the abilities and the encounter rate stay the game's, and a species keeps its own levels on that map.
- A map with species of one half only does not change. No species is ever at zero.
- Grass, water and rods on outdoor maps. Not in caves or buildings, nor for roamers, outbreaks, Feebas's tiles, legendaries, Rock Smash or tutorials.
- NATIONAL's guests get more night species where a map has none, so that the night is noticed from the first routes on.
- **Which clock:** adv_day's when it is installed. Without it, the game's own in Hoenn; in FireRed and LeafGreen, where there is none, the row has no effect and says so.
- DexNav: a sun or a moon beside those species, with the shares of that hour. The Pokedex's WHERE tab: both marks and both shares; the notebook and the dark case, the mark and the better share.
- adv_challenge's WILD SCALING acts after this, as it does with the guests.

## Pull requests

| # | Where | What |
| --- | --- | --- |
| 1 | adv-day | Harness, mod skeleton, the clock, the options page, exports, this plan |
| 2 | adv-day | The colours, with a picture of each part and each weather; the hour on START (picture first) |
| 3 | adv-dex | TIME OF DAY: the list of species (table to gpicart first), the tables, NATIONAL's new night guests. Done |
| 4 | adv-dex | Sun and moon in the DexNav and the Pokedex (picture first). Done |
| 5 | adv-day | Lights: the mechanism and Hoenn (pictures first) |
| 6 | adv-day | Lights: Kanto and the Sevii Islands (pictures first) |
| 7 | adv-day | The bed, Espeon and Umbreon |
| 8 | both | Closing: the mods together, the debug menu's row for the hour, docs, release tooling |

Order: 1 first. Then 2 and 3 in parallel. 4 after 3; 5 after 2, 6 after 5; 7 after 1; 8 last.

Functions stay under about 40 lines, one job each.

## Tests

- Unit tests per module, against `.upstream/`: the clock (lengths, midnight, old saves), the parts and their blend, the swapped tables.
- **Shares report**: per game, map and hour, the real odds of each species. It fails if a species of a map is at zero at any hour.
- adv_dex's coverage report still ends empty with TIME OF DAY on.
- Drivers on the five games for every pull request that touches the map, the tables or a screen.
- Berries and tides: a driver plays a day of 24 minutes and checks that the game's clock did not move with it.

## Other mods

- `day_night` (somekindawizard) draws the same thing in Hoenn: both together would tint twice, so adv_day declares the conflict.
- adv_challenge and adv_moves do not read the hour.

## Out of this plan

Battle backgrounds by the hour, people who come and go with the hour, daily events for Kanto, music by the hour.
