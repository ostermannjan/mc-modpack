# Storage, Backpacks, Tree Felling and Vein Mining Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Sophisticated Storage/Backpacks (+ Create integrations), Tree Harvester, VeinMiner (+ enchantment addon) and Enchantment Descriptions to the pack, tested and deployed.

**Architecture:** Mods are added as packwiz metafiles from Modrinth with explicit sides; behaviour is set through each mod's config file committed under `config/`; the smoke harness (`tests/server-checks.txt`, mod-set lists) proves they load and are configured; the server set is rebuilt and deployed to DatHost.

**Tech Stack:** packwiz, NeoForge 21.1.268, PowerShell smoke harness, Prism client test.

**Spec:** `docs/superpowers/specs/2026-12-01-storage-backpacks-veinmining-design.md`

## Global Constraints

- Minecraft 1.21.1, NeoForge 21.1.268, Create 6.0.10; Modrinth sources.
- Vein mining only with the enchantment; ores only, no logs.
- No second storage network; no Apotheosis.
- No KubeJS handler on world-generation threads.
- Code, comments and docs in English; in-game texts German.

## Review Focus

- Two Kotlin language providers (KotlinLangForge for VeinMiner, Kotlin for Forge already present): the server and the client must still boot; covered by the smoke boot (Task 1) and the client join test (Task 3).
- A tool without the enchantment must not vein mine: pinned by a config check in Task 2 (the harness has no player to break blocks; the owner verifies in game).
- Logs must not be vein mined (Tree Harvester owns trees): config check in Task 2.
- Tree Harvester is server only and must not land on clients: `tests/server-only-mods.txt` entry in Task 1, checked by the client test.
- Enchantment Descriptions and its libraries are client only and must not land on the server: `tests/client-only-mods.txt` entries in Task 1, checked by `smoke-server.ps1` and `build-server.ps1`.

---

### Task 1: Add the mods with correct sides

**Files:**
- Create: `mods/*.pw.toml` for sophisticated-core, sophisticated-storage, sophisticated-storage-create-integration, sophisticated-backpacks, sophisticated-backpacks-create-integration, tree-harvester, veinminer, veinminer-enchantment, kotlin-lang-forge, enchantment-descriptions, bookshelf-lib, prickle
- Modify: `index.toml` (packwiz refresh), `tests/expected-mods.txt`, `tests/client-only-mods.txt`, `tests/server-only-mods.txt`, `docs/mods.md`

**Interfaces:**
- Produces: mod ids in the lists, used by every later smoke run.

- [ ] **Step 1: Add the metafiles** with `packwiz modrinth add <slug>` (GODEBUG not needed for Modrinth). Sides: `tree-harvester` → `server`; `enchantment-descriptions`, `bookshelf-lib`, `prickle` → `client`; all others `both`.
- [ ] **Step 2: Extend the lists.** `tests/expected-mods.txt` gets the server-side mod ids (read the real ids from the jars after the first install, e.g. `sophisticatedcore`, `sophisticatedstorage`, `sophisticatedbackpacks`, the two create-integration ids, `treeharvester`, `veinminer`, the enchantment addon id, the KotlinLangForge id); `tests/client-only-mods.txt` gets the Enchantment Descriptions, Bookshelf and Prickle ids; `tests/server-only-mods.txt` gets `treeharvester`.
- [ ] **Step 3: Run the smoke server.** Run: `powershell -File scripts/smoke-server.ps1`. Expected: all checks PASS, including `PASS: mod set` and `PASS: no client-only mods on the server`. A Kotlin provider clash shows as a boot failure: stop and report it with the log lines.
- [ ] **Step 4: Register entries** in `docs/mods.md` (new section "Quality of life (2026-12)", one line per mod with why).
- [ ] **Step 5: Commit** `feat: add storage, backpacks, tree felling and vein mining mods`.

### Task 2: Configure VeinMiner and Tree Harvester

**Files:**
- Create/Modify: VeinMiner and VeinMiner Enchantment config files under `config/` (names as the mods generate them on the Task 1 boot), Tree Harvester config under `config/`
- Modify: `tests/server-checks.txt`

**Interfaces:**
- Consumes: the generated default configs from the Task 1 smoke run (`.run/server/config/`).

- [ ] **Step 1: Write the failing checks** in `tests/server-checks.txt`, as `@file <config path> => <text>` lines that pin: enchantment required for vein mining; the vein-mineable block list contains ore tags only (no `#minecraft:logs`); Tree Harvester requires an axe. Exact keys come from the generated files.
- [ ] **Step 2: Run the smoke server.** Expected: the new checks FAIL against the defaults (or PASS where a default already matches; then the check still pins it).
- [ ] **Step 3: Copy the configs into `config/`** with the values above; leave every other value at its default.
- [ ] **Step 4: Run the smoke server.** Expected: all checks PASS.
- [ ] **Step 5: Commit** `feat: vein mining by enchantment only, ores only; tree felling with axes`.

### Task 3: Client test, publish and deploy

**Files:**
- Modify: none (operations)

- [ ] **Step 1: Client join test.** Run `scripts/smoke-server.ps1 -KeepRunning` and `scripts/smoke-client.ps1`. Expected: `PASS: client joined ...` and `PASS: no server-only mods on the client`.
- [ ] **Step 2: Push** `main` (players update on their next launch).
- [ ] **Step 3: Rebuild and deploy** the server set: `scripts/build-server.ps1 -PackUrl https://raw.githubusercontent.com/ostermannjan/mc-modpack/main/pack.toml`, then the owner runs `scripts/deploy-dathost.ps1` (stop the server first, start it after). Expected: `PASS: deployed`, server console shows `Done (`.
