# Warpath

A PvP rank and gear guide for **World of Warcraft: Forever** (interface 16001).
It tells you what to buy, in what order and at which rank, tracks everything
against its cap, and gives each battleground a tab with a map, routes and
notes for your role.

Data is for PvP season 1 (client 1.60.1, researched late December 2026).

## Install

1. Copy this folder to `World of Warcraft\_forever_\Interface\AddOns\Warpath`.
2. Restart the game (a new addon needs a full restart, not `/reload`).
3. On first login the window opens on **Setup**: pick your role. `/wp` opens
   it again later.

## What it covers

| | Horde | Alliance |
| --- | --- | --- |
| Rank ladder, level gates, weekly caps, honor and mark tracking | yes | yes |
| Per-battleground record (wins, honor and rank points per match and hour) | yes | yes |
| Battleground maps, markers and routes | yes | yes, drawn from the Horde side |
| Gear route with item tooltips and try-on | yes | not yet |

Gear route depth by class:

- **Warrior** (Protection, Arms/Fury) and **Hunter** (Beast Mastery,
  Marksmanship, Survival): full route - honor set in buy order, epic upgrades
  by rank, weapons, battleground reputation gear - and role-specific
  battleground notes.
- **Other classes**: the honor set and epic upgrades where the item list is
  known, shared trinkets, and general melee / caster / healer notes.

## Tabs

- **Setup** - role choice and options.
- **Reputation** - every reputation your gear route asks for, closest first: where you
  stand, what it still unlocks, a numbered plan from here (marks you can hand in
  today, one-time quests, how many matches and hours), every way to earn it
  ranked by reputation per hour, and maps you can switch between - the route to
  run inside the battleground for the most reputation, the Orgrimmar turn-in
  loop, and the quartermaster. Blizzard publishes no reputation rates, so the
  match figures start from player reports and are replaced by your own after
  three logged matches. `/wp rep`, or `/wp rep ab` for one faction.
- **Route** - the whole gear plan by level bracket. Hover a row for the item
  tooltip and why it is there; click to try it on; shift-click to link;
  right-click to mark it done.
- **This week** - rank points, honor and marks against their caps, what you
  earned this reset, what to queue next, reputation still needed and how to
  earn it, and map pins for vendors.
- **WSG / AB / DI / AV** - the battleground map with markers and routes, your
  record there, and notes for your role.

## Settings and About

The gear at the top right opens Settings: background opacity, window size, the login reminder, hide in combat, lock in place, which view `/wp` opens on, and the clean-up buttons. The **i** beside it opens About: who made Warpath and the other addons by the same author, each with an address to copy. Clicking the faction crest in the header swaps the window between Horde red and Alliance blue; it starts on your character's side.

## Commands

`/wp` toggle - `/wp setup` - `/wp role <key>` - `/wp route` - `/wp week` -
`/wp wsg|ab|di|av` - `/wp caps` - `/wp next` - `/wp vendors` - `/wp status` -
`/wp here` and `/wp fix <marker>` (inside a battleground: print your map
position / move a marker to where you stand) - `/wp honor <n>` - `/wp reset`.

## How reliable is the data

- Item IDs and stats come from Wowhead's Forever tooltips; prices and rank
  requirements from fan guides. Where guides disagree the step says
  "Unverified". **Open a PvP vendor once and Warpath replaces its prices and
  IDs with what the vendor actually shows.**
- The level gates on rank (3 below level 40, 5 below 50, 7 below 60) and the
  missing rank points in Alterac Valley are player reports, not Blizzard
  statements.
- Map marker positions for Warsong Gulch, Arathi Basin and Alterac Valley were
  calculated from the classic object positions, and Darkspear Islands' come
  from guide sites. They are close, not exact - `/wp fix` corrects one.
- Battleground notes are classic-era tactics plus the Forever hotfixes through
  22 December 2026.

## Adding a class

Everything class-specific is one table in `Classes.lua` (item IDs, buy order,
weapons, extras) and, optionally, note sections tagged with the role in
`Data_BG_Roles.lua`. `Route.lua` builds the route from that; nothing else
needs to change.

## Files

`Theme.lua` the look (faction colours, dialog frame, wells, chips; shared with WoW AI) -
`Panels.lua` the Settings (gear) and About (i) panels -
`Data.lua` shared facts - `Route.lua` route builder - `Classes.lua` class
kits - `Data_BG.lua`, `Data_BG_Roles.lua` battleground maps and notes -
`Core.lua` character state, scoring, tracking, commands - `Battlegrounds.lua`
map canvas and records - `UI.lua` the window.

Optional: with Baganator installed, your battleground marks are added to its
currency bar.

## Adding a reputation

The Rep tab is data-driven. One `D.RegisterRep({ ... })` call in `Data_Rep.lua`
adds a reputation: its sources (`methods`), what its quartermaster sells
(`rewards`), and its maps and routes (`maps`, on a battleground's map or any
world zone by map ID). The file's header documents every field. A route step
points at it with `rep = { "<key>", standing }` and the tab picks up the goal,
the tracking and the plan by itself - so a world faction needed for a
best-in-slot piece is one table, no code.

## Credits

Made by Hadrian Maarlowe (Horde) for our guild. Corrections and data for other classes are welcome.
