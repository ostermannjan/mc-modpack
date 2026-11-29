# M3 Progression Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Interlocked progression over five tiers: tier keys from the engineer (village), dungeon loot and bosses gate Create brass automation, trains, flight and endgame parts; dungeon chests carry tiered Create loot; FTB Quests guides tiers 1–3 in German.

**Architecture:** Gate items are KubeJS items. Recipe gates are KubeJS recipe edits at datapack load (kept catalysts via `keepIngredient` for once-per-team unlocks, consumed items for recurring demand). Loot is injected with `LootJS.lootTables` (edits table data at reload, no JS at roll time). Quests are SNBT files generated from one Python source (`scripts/gen_quests.py`). New `/modpack` subcommands expose recipe inputs, loot rolls and far structure lookups to the smoke harness.

**Tech Stack:** KubeJS 7 + MoreJS (in), LootJS 3.7, FTB Quests / Library / Teams / XMod Compat (CurseForge, `GODEBUG=http2client=0`), Bosses of Mass Destruction 1.3.3 (+ CERBON's API, Cloth Config), smoke harness from M1/M2.

**Spec:** `docs/superpowers/specs/2026-11-28-create-modpack-design.md` (7.5, 7.6)

## Global Constraints

- Everything from M1/M2 still holds; in particular **no KubeJS handler on events that fire during world generation**, and no LootJS `modifiers`/`onDrop` (they run at roll time on arbitrary threads). Only `LootJS.lootTables`.
- Hybrid gating (owner): boss drops unlock once per team (kept catalysts); engineer goods are consumed in advanced recipes; dungeons supply recurring materials.
- Quest texts German (`fallback_locale: "de_de"`); files, ids, comments English. Quest coin rewards are per player (~10 players): keep them small.
- Remove `bosses_of_mass_destruction:levitation_block` (creative flight would bypass Aeronautics).
- World-gen affecting changes (boss structures, biome tags) are final before M4 pre-generation.

## Gate design (my call, tune in playtesting)

| Tier step | Key | Source | Recipe effect |
|---|---|---|---|
| 1→2 Brass | `kubejs:brass_blueprint` "Messing-Bauplan" | engineer L1 | kept in `create:brass_hand` (deployers, mechanical arms, crafters' hands) |
| 2→3 Trains | `kubejs:rail_seal` "Eisenbahnsiegel" | mid/hard dungeon loot | consumed in `create:controls` (every train) |
| 3→4 Flight | `kubejs:sky_compass` "Himmelskompass" (from 2 × `bosses_of_mass_destruction:ancient_anima`, Night Lich) | boss | kept in `simulated:physics_assembler` and `simulated:swivel_bearing` |
| 3→4 Flight (recurring) | `kubejs:precision_bearing` "Präzisionslager" | engineer L3 | consumed in `aeronautics:propeller_bearing` |
| 4→5 Endgame | `kubejs:master_seal` "Meister-Siegel" (mechanical crafting: obsidian heart + blazing eye + `kubejs:engineering_charter` (engineer L5) + sturdy sheets) | bosses + village + Create | kept in `aeronautics:gyroscopic_propeller_bearing`, `aeronautics:smart_propeller`, `simulated:navigation_table` |

## Review Focus

1. **A gated item is still obtainable another way** (a second recipe, another mod's recipe, loot, a trade). Expected: only the gated path. Pinned in Task 3 (`modpack recipesfor` lists every recipe producing the item).
2. **Lich Towers never generate under Terralith/Tectonic** (vanilla-only biome tag). Expected: locatable. Pinned in Task 1.
3. **Loot injection misses a table namespace or floods chests.** Expected: early/mid/hard keys appear at the intended rates. Pinned in Task 4 (seeded roll counts).
4. **Quest files fail to load** (bad SNBT, duplicate ids). Expected: FTB Quests loads all chapters. Pinned in Task 5.
5. **Coin inflation from quest rewards × 10 players.** Expected: total quest coins for tiers 1–3 per player stay below ~2 crowns (1024 spurs). Pinned in Task 5 (generator asserts the total).

---

### Task 1: Mods, party system, boss setup

**Files:** packwiz `mods/*` (FTB Quests, FTB Library, FTB Teams, FTB XMod Compat via `packwiz cf add`; `lootjs`, `bosses-of-mass-destruction-forge` via Modrinth), `config/openpartiesandclaims-server.toml`, `kubejs/data/bosses_of_mass_destruction/tags/worldgen/biome/collections/cold.json`, `kubejs/server_scripts/progression/bosses.js`, `kubejs/server_scripts/dev_commands.js`, `tests/*`, `docs/mods.md`.

- [ ] Failing checks: expected modIds (`ftbquests`, `ftblibrary`, `ftbteams`, `ftbxmodcompat`, `lootjs`, `bosses_of_mass_destruction` + deps as found); `@file config/openpartiesandclaims-server.toml => primaryPartySystem = "ftb_teams"`; `modpack recipe bosses_of_mass_destruction:levitation_block => recipe: absent`; `modpack locatefar bosses_of_mass_destruction:lich_tower => found` (new subcommand: `findNearestMapStructure` radius 200 chunks from spawn, prints `found <x> <z>` / `none`).
- [ ] Run smoke → FAIL.
- [ ] Add mods; set OPAC party system; biome tag append (`replace: false`, `#c:is_snowy`, `#c:is_cold`); remove the levitation block recipe; add `locatefar`.
- [ ] Run smoke → PASS. Commit `feat: add FTB Quests, LootJS and Bosses of Mass Destruction`.

### Task 2: Gate items and engineer stock

**Files:** `kubejs/startup_scripts/gate_items.js`, `kubejs/assets/kubejs/textures/item/*.png` (generated placeholders), lang `de_de`/`en_us`, `kubejs/server_scripts/villagers/engineer_trades.js`, `tests/server-checks.txt`.

- [ ] Failing checks: engineer L1/L3/L5 offerlists contain `kubejs:brass_blueprint`, `kubejs:precision_bearing`, `kubejs:engineering_charter` (summon engineers with `VillagerData.level` 1/3/5 and `Offers` absent; use `offerlist` and check substrings).
- [ ] Register items (`brass_blueprint` unstackable; `rail_seal`; `sky_compass` epic, unstackable, fire resistant; `precision_bearing`; `engineering_charter`; `master_seal` epic, unstackable). Engineer stock: L1 brass blueprint (8 emeralds), L2 electron tube (6), L3 precision bearing (6), L4 sturdy sheet (12), L5 engineering charter (24). Texts German/English.
- [ ] Run smoke → PASS. Commit `feat: add tier gate items and engineer stock`.

### Task 3: Recipe gates

**Files:** `kubejs/server_scripts/progression/gates.js`, `dev_commands.js`, `tests/server-checks.txt`.

- [ ] New subcommands: `modpack recipesfor <item>` → `recipesfor: <n> <ids>` (every recipe whose result is the item); `modpack inputs <recipe id>` → `inputs: <ingredient ids>`.
- [ ] Failing checks, per gated item: `recipesfor` shows exactly one recipe with id `modpack:<name>`, and `inputs` contains the key. Items: `create:brass_hand` (brass_blueprint), `create:controls` (rail_seal), `simulated:physics_assembler` and `simulated:swivel_bearing` (sky_compass), `aeronautics:propeller_bearing` (precision_bearing), `kubejs:sky_compass` (ancient_anima), `kubejs:master_seal` (obsidian_heart, blazing_eye, engineering_charter), `aeronautics:gyroscopic_propeller_bearing`, `aeronautics:smart_propeller`, `simulated:navigation_table` (master_seal).
- [ ] Implement: remove original recipes by id (and any other recipe producing the item, found via `recipesfor`), re-add as shaped with the same shape plus the key; `keepIngredient` for kept keys; `master_seal` as `create:mechanical_crafting` via `event.custom`.
- [ ] Run smoke → PASS. Commit `feat: gate brass, trains, flight and endgame recipes`.

### Task 4: Tiered dungeon loot

**Files:** `kubejs/server_scripts/progression/loot.js`, `dev_commands.js`, `tests/server-checks.txt`.

- [ ] New subcommand: `modpack loot <table> <rolls> <item>` → rolls the table N times with a fixed seed on the server thread and prints `loot: <item> <count of rolls containing it>/<rolls>`.
- [ ] Tiers (my call): **early** = `betterdungeons:*`, `nova_structures:chests/dungeon_[1-3]`, `minecraft:chests/abandoned_mineshaft` → andesite alloy, cogwheels, zinc nuggets, copper sheets; **mid** = `nova_structures:chests/dungeon_[4-7]`, `better(deserttemples|jungletemples|witchhuts):*` → brass ingots, electron tubes, `kubejs:rail_seal` (~15 % of chests); **hard** = `betterstrongholds:*`, `betterfortresses:*`, `betteroceanmonuments:*`, `nova_structures:chests/end_castle/*` → precision mechanisms, sturdy sheets, `kubejs:rail_seal` (~35 %).
- [ ] Failing checks: rail seal appears in a mid table (count > 0 of 200) and never in an early table (0/200); andesite alloy appears in an early table.
- [ ] Implement with `LootJS.lootTables(e => e.modifyLootTables(<regex>).createPool(...))`, table ids taken from the jars.
- [ ] Run smoke → PASS. Commit `feat: inject tiered Create loot into dungeon chests`.

### Task 5: Quests for tiers 1–3

**Files:** `scripts/gen_quests.py` (source of truth), generated `config/ftbquests/quests/**` (committed), `tests/server-checks.txt`, `README.md`.

- [ ] Generator: deterministic 16-hex ids from quest keys, chapters `arrival`, `brass`, `trains`; German titles/descriptions in `lang/de_de.snbt`; per-player coin rewards; asserts unique ids and total coin rewards ≤ 1024 spurs per player. Chapter 1 starts with "Willkommen" (checkmark, 2 cogs). Quests mirror the gate design (e.g. "Kauf einen Messing-Bauplan", "Finde ein Eisenbahnsiegel", "Bau deine erste Lok").
- [ ] Failing check: server log after boot shows FTB Quests loaded the three chapters (exact log line found on first boot) or `ftbquests reload` succeeds without errors.
- [ ] Run generator, run smoke → PASS. Commit `feat: add quests for tiers 1-3`.

### Task 6: Client check and docs

- [ ] Client join test PASS; gate item textures/lang present (no missing-texture warnings for `kubejs:item/*`); `docs/mods.md` progression section; README quest workflow (edit `scripts/gen_quests.py`, regenerate, commit).
- [ ] Commit `docs: register progression mods and quest workflow`.

## Deferred

- Quest chapters 4–5 (after launch, spec 7.10).
- Making bosses repeatable (Brimstone Nectar exists; owner decided bosses need not be).
- Removing Cataclysm-style extra content (not installed).
