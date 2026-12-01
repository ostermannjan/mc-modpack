# Storage, backpacks, tree felling and vein mining (short design)

Status: approved by the owner on 2026-12-01 ("Standard").

## Intent

The group misses quality-of-life basics: better chests, backpacks, felling a whole tree at once and
vein mining. They should arrive without weakening the pack's pillars: Create stays the way to move
and store items at scale, and trading keeps its value.

## Goals

- Upgradable chests and barrels that also work on Create contraptions and trains.
- Backpacks with upgrades, also usable on contraptions.
- Whole trees with one axe chop, saplings replanted.
- Vein mining as an enchantment (mid-game), obtainable at the enchanting table, from librarians for
  coins, or automated through Create Enchantment Industry.
- Tooltips that explain every enchantment.

## Non-goals and anti-goals

- No second storage network (AE2, Refined Storage, Tom's Simple Storage): Create 6's stock keeper and
  packages are the network; the spec rules out overlapping storage systems.
- No RPG enchanting overhaul (Apotheosis): affixes and gems are an RPG layer the spec excludes.
- Vein mining must not be available from the start (it would skip early Create mining progress).

## Constraints

- Minecraft 1.21.1, NeoForge 21.1.268, Create 6.0.10; Modrinth sources (all have current builds).
- Server-side mods must also be deployed to DatHost; players and server update together.
- No KubeJS handler on world-generation threads (existing hard rule).

## Approaches (owner picked the standard set)

| Need | Picked | Considered | Why |
|---|---|---|---|
| Storage | Sophisticated Storage + Create Integration | Tom's Simple Storage, AE2, Refined Storage | Upgradable containers complement Create's network; the others replace it. |
| Backpacks | Sophisticated Backpacks + Create Integration | Traveler's Backpack | Same family and upgrade system as the storage; Traveler's has more flavour, fewer upgrades. |
| Tree felling | Tree Harvester (server only, uses Collective already in the pack) | FallingTree | No client download; FallingTree could gate felling behind an enchantment, not wanted now. |
| Vein mining | VeinMiner + VeinMiner Enchantment | TheIllusiveC4 Vein Mining (no 1.21.1 build), small single-author mods | Widely used, current; the addon makes vein mining enchantment-only. |
| Enchant info | Enchantment Descriptions (client only) | — | Players see what each enchantment does. |

## Decisions

- VeinMiner works on ores only (no logs): Tree Harvester owns tree felling, so the two do not overlap.
- The vein mining enchantment stays obtainable from tables, librarians and books (the M2 offer
  conversion prices librarian trades in coins automatically).
- New dependencies: Sophisticated Core, KotlinLangForge (VeinMiner), Bookshelf and Prickle
  (Enchantment Descriptions, client only).

## Left to the builder

- Mod sides per Modrinth metadata (Tree Harvester server, Enchantment Descriptions + its libraries
  client, the rest both).
- Exact VeinMiner config keys for "ores only" and "enchantment required".
- Risk to verify first: KotlinLangForge next to Kotlin for Forge (two Kotlin providers).
- Smoke checks for the new mods, register entries in `docs/mods.md`, deploy to DatHost.
