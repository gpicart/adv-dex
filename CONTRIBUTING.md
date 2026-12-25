# Working on this repository

Advance Dex is developed here, in the open: every change is a pull request to `main`. These are the rules a pull request follows.

## The rules

- **English.** Code, comments, docs, commit messages and pull requests are in English.
- **No private name or address.** Commits are made with a GitHub no-reply address (`<id>+<login>@users.noreply.github.com`), as author and as committer.
- **No ROM and nothing extracted from one**: no ROM, save, state, cache or game data. The player supplies their own ROM. Facts the mod needs about the games are typed by hand.
- **Never touch the engine.** Public hooks first; patches (permission `engine_internals`) only where no hook exists.
- **No file over 1 MiB**, and no screenshots or mock-ups in the repository.
- **Short functions**: up to about 40 lines, one job each.
- **One squashed commit per pull request.**
- **A feature starts with a plan** in `docs/dev/`. Bug fixes and very small changes skip this.
- **What the player sees is written down.** A change the player can notice adds its line to `CHANGELOG.md` and updates the README in the same pull request.

## Layout

- `adv_wild/`, `adv_dexnav/`, `adv_pokedex/`, `adv_shiny/`, `adv_evos/`: a mod each (`manifest.json`, `main.lua`, `src/`, `tests/`). Their tests are `<mod>/tests/*_test.lua`; they run on LuaJIT from the repository's root, with gen1recomp's modules taken from `.upstream/`.
- `adv_dex/`: the pack that asks for the five, with no code of its own ([the plan](docs/dev/split-plan.md)). Its `tests/` has what tries them together.
- `shared/`: what the mods have in common. Each mod carries its own copy in `src/shared/`: change the file in `shared/`, run `tools/sync_shared.sh`, commit both. A test fails when a copy differs.
- `adv_debug/`: the debug menu to test the adv_* mods by hand ([its README](adv_debug/README.md)). Development only: never in a Release; `tools/release.sh --dev` packs it alone.
- `tools/`: the engine pin (`upstream.sh`), the game driver (`driver.sh`), the public and identity checks. `upstream.sh` and `driver.sh` are shared as they are with gpicart/adv-moves and gpicart/adv-challenge: a change to one goes to all.
- `tools/story/`: the bot that plays a game's story ([the plan](docs/dev/story-bot-plan.md)). Development only.
- `docs/dev/`: the plans, how to release ([releasing.md](docs/dev/releasing.md)), the mod index entries.

## Before a pull request

    scripts/preflight.sh --title "<title>" --body-file <body.md>   # before opening it
    scripts/preflight.sh --pr <number>                             # before asking for the merge

It merges `origin/main` into the branch, then runs `luacheck .`, every suite (`scripts/test.sh`), `tools/public_check.sh` and `tools/identity_check.sh`.

## Drivers

A driver plays the real game headless with the mod installed. It needs the player's own ROMs:

    tools/upstream.sh
    EMERALD_ROM=<path> tools/driver.sh adv_dex/tests/drivers/options.lua
    VERSION=firered FIRERED_ROM=<path> tools/driver.sh adv_dex/tests/drivers/options.lua
    VERSION=leafgreen LEAFGREEN_ROM=<path> tools/driver.sh adv_dex/tests/drivers/options.lua
    VERSION=ruby RUBY_ROM=<path> tools/driver.sh adv_dex/tests/drivers/options.lua
    VERSION=sapphire SAPPHIRE_ROM=<path> tools/driver.sh adv_dex/tests/drivers/options.lua

`adv_debug/tests/drivers/debug.lua` drives the debug menu the same way, and `dex.lua` there its Advance Dex page. Each mod's drivers are in its own `tests/drivers/`; `DRIVER_MODS="adv_shiny"` installs that one alone.

`tools/combinations.sh` plays with the pack, each of its mods alone and the five minus one, on the game `VERSION` says: run it when a change touches what one mod asks of another.

With Kanto and Hoenn in one game the driver is the other repository's, which imports both games. From a checkout of gpicart/adv-across-the-sea beside this one:

    export EMERALD_ROM=<path> FIRERED_ROM=<path>
    tools/driver.sh ../adv-dex/adv_wild/tests/drivers/sea.lua ../adv-dex/adv_wild
    tools/driver.sh ../adv-dex/adv_dex/tests/drivers/sea.lua ../adv-dex/adv_{wild,dexnav,pokedex,evos,shiny}
    tools/driver.sh ../adv-dex/adv_debug/tests/drivers/sea.lua ../adv-dex/adv_debug

What a mod does by region goes through `shared/Regions.lua`, never by the game's name: in any other game it answers one region, its own.

## The story bot

It plays any of the five games by itself, on foot, from NEW GAME to the Hall of Fame, with every mod installed, and says at each stop what failed:

    EMERALD_ROM=<path> tools/story/run.sh                             # this repository's mods
    EMERALD_ROM=<path> tools/story/run.sh <folder>/adv_moves ...      # and other ones
    DRIVER_MODS=none EMERALD_ROM=<path> tools/story/run.sh            # the game alone
    VERSION=firered FIRERED_ROM=<path> tools/story/run.sh             # or leafgreen, ruby, sapphire, each with its ROM
    STORY_FROM=flannery STORY_TO=norman tools/story/run.sh            # a stretch, from the last run's saves

    STORY_OPTIONS=all tools/story/run.sh                              # every option on; or ultra
    STORY_TEAM=fair tools/story/run.sh                                # a team a player would have, at its own levels

After each stop it also runs the mods' own checks, one file a mod in `tools/story/checks/`: a new feature that the story goes past adds its check there. Once a badge it visits the town's mart and the tutors, and the game is saved, closed and continued from the title.

When a stop fails, play it without mods too: if it still fails, it is the engine or the bot, not the mods. `tools/story/run.sh` lists what else can be set. Its team does not faint: it says that the story can be played, not that it is well balanced.

`STORY_TEAM=fair` is for the balance. It is in `tools/story/fair/roster.lua`; its Pokemon have the levels their battles gave, share the experience, use what they learn by level and their HMs, and are healed between battles, with no items in one. When they lose, the bot goes back to its last save, puts the best against that foe in front and trains two levels more each time; after twelve goes the stop is played with the sturdy team. The report has a table with the levels at each badge, the battles lost and the levels trained. Compare two runs of it (without a mod and with it), not one with what a player does: the bot meets few wild Pokemon, picks moves by power alone and never switches.

Each game is imported once into the LOVE identity `adv-mods-drivers` and reused after that. LOVE 11.5 and xvfb are needed (`apt-get install love luajit xvfb`).
