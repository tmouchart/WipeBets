# WipeBets

A social betting addon for World of Warcraft: Midnight (12.0).

Place bets on what happens next in your group — who dies, who wipes, who tops the meters. Scores are tracked across rounds throughout your dungeon or raid run.

## Features

- **Who Dies Next?** — Vote on the next group member to die
- Auto-detection via combat log
- Scores tracked across rounds
- Syncs between all players with the addon
- New players joining mid-run get synced automatically
- Works in parties (2-5) and raids

## Install

Copy the `WipeBets/` folder into your WoW addons directory:

```
World of Warcraft/_retail_/Interface/AddOns/WipeBets/
```

Reload UI or restart the game.

## Commands

| Command | Description |
|---------|-------------|
| `/wb` | Start a game |
| `/wb stop` | End the game and show final scores |
| `/wb score` | Show the scoreboard |
| `/wb test` | Start with fake players (solo testing) |
| `/wb test kill <name>` | Simulate a player death |
| `/wb help` | Show all commands |

## How It Works

Players in your group vote on who they think dies next. When someone dies, correct guesses earn +1 point. A new round starts automatically. At the end of the run, use `/wb stop` to see the final podium.

Communication between players uses hidden addon messages (`C_ChatInfo.SendAddonMessage`) — nothing is visible in chat.

## Planned

- **Wipe or Not?** — Bet before each boss pull
- **Key Result** — Predict deplete / +1 / +2 / +3 in M+
- **DPS Ranking** — Predict the top 3 DPS via `C_DamageMeter`
- **Boss Kill Time** — Guess the kill time bracket
- **First Blood** — Who dies first on a boss

## Requirements

- World of Warcraft: Midnight (Interface 120000)
- Must be in a group or raid
