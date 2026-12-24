# List yourself from OpenSpot's window

## State

Open: probe written (`/openspot probe list`), waiting for the in-game result.

## What to build

A "List" button in OpenSpot's window that lists the player (or party) for the ticked activities with `C_LFGList.CreateListing`, and "Delist" (`RemoveListing`) when listed. Only if the client lets an addon call these from a click.

## Acceptance criteria

- [ ] `/openspot probe list` run in game: CreateListing's argument shape, whether it is blocked (ADDON_ACTION_BLOCKED/FORBIDDEN), and whether the entry appears
- [ ] If allowed: List/Delist button, smoke-tested; if blocked: drop the idea and note it in the README
