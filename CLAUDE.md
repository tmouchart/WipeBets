# WipeBets - Addon WoW Midnight

## What is this

WipeBets is a social betting addon for World of Warcraft: Midnight (12.0). Players bet on events during dungeons and raids (who dies next, wipe or not, key result, DPS ranking). Scores accumulate across rounds.

## Repo structure

```
WipeBets/
  WipeBets.toc   -- Addon metadata (Interface 120000, SavedVariables: WipeBetsDB)
  Core.lua        -- Game logic, communication protocol, event handling, slash commands
  UI.lua          -- Frames, vote buttons, scoreboard, minimap button
```

## Key technical details

- **Addon prefix**: `WBET`
- **Global**: `WipeBets` (aliased as `WB` internally)
- **Slash commands**: `/wb`, `/wipebets`
- **Communication**: `C_ChatInfo.SendAddonMessage` on PARTY/RAID channels (invisible to players)
- **Death detection**: `COMBAT_LOG_EVENT_UNFILTERED` → `UNIT_DIED` subevent
- **DPS data** (planned): `C_DamageMeter` API (Blizzard's built-in meter, readable by addons)
- **Bandwidth limits**: 10 msg burst, 1 msg/sec recovery, 255 chars/msg, ~800 bytes/sec sustained

## Message protocol

- `HELLO` — announce presence, triggers state sync from others
- `VOTE:<target>` — player voted for target
- `DEAD:<name>` — player death detected, start new round
- `SYNC:<round>:<scores>:<votes>` — full state sync for late joiners

## How to install for testing

Copy the addon folder into WoW's addon directory:

```bash
cp -r WipeBets "/Applications/World of Warcraft/_retail_/Interface/AddOns/"
```

In-game: Character select → AddOns → enable WipeBets → `/wb test` to test solo with fake players.

## How to test solo

```
/wb test              -- Start with fake players (Legolas, Thrall, Jaina, Arthas + you)
/wb test kill Thrall  -- Simulate a death
/wb score             -- Check scoreboard
/wb stop              -- End game
```

## Planned bet types

- Who Dies Next (done)
- Wipe or Not? (per boss pull, raid)
- Key Result (deplete/+1/+2/+3, M+)
- DPS Ranking (predict top 3 via C_DamageMeter)
- Boss Kill Time (time brackets)
- First Blood (who dies first on boss)

## WoW Midnight API notes

- Secret Values system restricts reading combat data programmatically — but social/non-combat addons are unaffected
- `C_DamageMeter.GetCombatSessionFromType(sessionType, meterType)` gives DPS/HPS rankings
- `ENCOUNTER_START` / `ENCOUNTER_END` events for boss timing
- `CHALLENGE_MODE_COMPLETED` event for M+ key result
