# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

OpenSpot is a World of Warcraft addon for the **WoW Forever** client (interface 16001, retail-style API, see `OpenSpot.toc`). It is a group finder window that shows only LFG listings with an open spot for the player (solo role ticks, party role counts, or recruiting for a listed party). User-facing behaviour is described in `README.md`; requirements in `docs/prd/openspot.md`; design decisions in `docs/adr/` (read the relevant ADR before changing behaviour it covers); work items in `docs/issues/`.

## Commands

Run from the repository root (paths in the test runners are relative):

    luajit tests/run.lua         # unit tests for the pure Core/ files
    luajit tests/smoke_test.lua  # loads every .toc file in order against a game stand-in and drives the window
    pwsh scripts/package.ps1     # builds dist/OpenSpot-<version>.zip and dist/release.json (WowUp, flavor "forever")

- There is no per-test filter. `tests/run.lua` loads each `tests/*_test.lua` as a chunk called with `(ns, test, eq)`; to run one file, temporarily trim that list. A new test file must be added to the list in `run.lua`.
- The release version comes from `## Version:` in `OpenSpot.toc`. The package script fails if the .toc lists a file that is missing from the package; only `Core/`, `Game/`, `Locales/`, the .toc, README and LICENSE ship.
- No lint/build step: Lua files load directly.

## Architecture

Every file receives `(addonName, ns)` via `...` and attaches its module to the shared namespace table (`ns.Fit`, `ns.Window`, ...). **Load order is the .toc order**, so a file may only use `ns.*` modules from files listed above it. Adding a file means adding it to `OpenSpot.toc` (and to `tests/run.lua` if it is a Core file).

- `Locales/enUS.lua` — `ns.L`, all user-visible strings.
- `Core/` — **pure** logic, no game API calls, plain tables in and out; this is what the unit tests cover. `Fit` decides whether a listing has an open spot (open spots = role template minus members' roles, members with no role count as DPS; default template 1/1/3 for 5-player dungeons) for a "want" in one of three modes: `solo`, `party`, `recruit`. `Selection` holds role ticks/party counts, `Activities` the checklist and level range, `Rows` sorting and short texts, `Summary` the "Showing X of Y" line, `Whispers` whisper/invite tracking with expiry.
- `Game/` — everything touching the client. `Listing` converts `C_LFGList` search results into the plain `listing` tables `Fit` takes; `Search` wraps `C_LFGList` (categories, activities, search, whisper); `Main` owns SavedVariables (`OpenSpotDB` account-wide: template/settings/report; `OpenSpotCharDB` per character: selection, ticked activities, whispers, invites) and the party, and broadcasts changes via `ns.Changed()` to functions registered in `ns.listeners`; `Window` draws the own window and rows; `Toggle` post-hooks (`hooksecurefunc`, never replaces) Blizzard's LFG toggles so OpenSpot's window docks beside Blizzard's (ADR 0005); `Options` is the settings panel; `Slash` handles `/openspot [settings|debug|probe]`.
- `Game/Skin.lua` is shared verbatim with most of the author's other addons, but not CraftProfit or RouteKeeper, whose copies differ. Keep the shared copies identical, including the `ACCENTS` table, which holds every addon's accent.

## In-game debugging

The user cannot copy chat output. `ns.Report` (used by `/openspot debug` and `/openspot probe`) both prints and stores lines in `OpenSpotDB.report`; after `/reload` read them from the SavedVariables file (path in the header of `Game/Report.lua`). The smoke test proves loading and wiring only, not real client behaviour — client assumptions are verified in game (see the "verify ... in game" issues).
