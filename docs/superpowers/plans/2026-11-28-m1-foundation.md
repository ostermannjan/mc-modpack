# M1 Foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A versioned packwiz modpack (1.21.1 NeoForge, Create 6.0.10) with the fixed Create mods, a curated addon set, the final world generation, multiplayer basics, shaders and Distant Horizons, proven by an automated server smoke test and a client join test.

**Architecture:** The repo is a packwiz project. Mods are `mods/*.pw.toml` metadata files; configs are plain override files. A PowerShell smoke harness installs the server side of the pack into `.run/server` from a local `packwiz serve`, boots a fresh world with `-Xmx12G`, runs console checks, and verifies the installed mod set. Economy, progression and deployment are later plans (see end).

**Tech Stack:** packwiz, NeoForge 21.1.x, Java 21 (Temurin), Go (to build packwiz), packwiz-installer-bootstrap, Prism Launcher, Windows PowerShell 5.1, git.

**Spec:** `docs/superpowers/specs/2026-11-28-create-modpack-design.md`

## Global Constraints

- Minecraft **1.21.1**, **NeoForge 21.1.x** (latest stable at init), **Create 6.0.10**. Create is never downgraded to keep an addon.
- **Create Aeronautics ≥ 1.3.3** with **Simulated**.
- Shaders: **Iris & Oculus Flywheel Compat ≥ 2.3.1**. Never Colorwheel (mutually incompatible).
- **Distant Horizons 3.x** on client **and** server.
- Prefer Modrinth sources (`packwiz mr add`). Use CurseForge (`packwiz cf add`) only when a mod is not on Modrinth; record that in `docs/mods.md`.
- Every mod's `side` in its `.pw.toml` must be correct (client / server / both).
- Forbidden (spec non-goals and anti-goals): teleport or instant personal travel (waystones, warp items, jetpacks), other ship/physics systems (Valkyrien Skies and its addons), auction house / global market mods, villager personality mods (MCA), RPG combat overhauls, villager pickup/breeding helpers (they break the no-breeding and immovable-engineer rules), bulk storage networks outside Create (AE2, Refined Storage). Create-built transport infrastructure is fine.
- Fallbacks per spec 7.10: Trading Floor fails → another Create villager-automation addon (e.g. Create: Villager Commerce), else drop. Steam 'n' Rails port fails → drop. CTOV vs Towns and Towers conflict → keep CTOV.
- Smoke-test memory ceiling: server runs with **`-Xmx12G`** (lower bound of the 12–16 GB budget).
- All files, scripts, comments and commit messages in English. In-game player texts German (none in this plan).
- Commit messages: no `Co-Authored-By` line, no "Generated with" line.
- Scripts must run on Windows PowerShell 5.1.
- Pack name and author are placeholders (`Create Modpack`, `tbd`) until the owner names the pack.

## Review Focus

1. **A client-only mod lands on the server, or a both-sides mod is missing on the client.** Expected: server refuses nothing, client joins without registry/channel mismatch. Pinned in Task 7 (client-only check on server + join test).
2. **A forbidden mod sneaks in as a dependency of an allowed addon.** Expected: smoke test fails and names it. Pinned in Task 2 (`tests/forbidden-mods.txt`, checked every run).
3. **CTOV and Towns and Towers suppress each other** (one village set never generates). Expected: both are locatable. Pinned in Task 5.
4. **Create shafts/cogs or moving contraptions render wrong with shaders on.** Expected: normal rendering; add Flywheel OIT Fix if broken. Pinned in Task 7 (visual checklist).
5. **The full mod set does not fit the server memory budget.** Expected: boots and runs checks within `-Xmx12G`. Pinned in Task 2 (harness JVM args), re-proven by every later smoke run.

---

### Task 1: Toolchain and repository

**Files:**
- Create: `.gitignore`, `pack.toml`, `index.toml` (via `packwiz init`)

**Interfaces:**
- Produces: `java` (21), `packwiz` on PATH; a git repo on branch `main`; `pack.toml` with `[versions] minecraft = "1.21.1"` and `neoforge = "21.1.<n>"`.

- [ ] **Step 1: Ask the owner for permission to install** via winget: `EclipseAdoptium.Temurin.21.JDK`, `GoLang.Go`, `PrismLauncher.PrismLauncher` (all from the winget community repo). Wait for a yes.
- [ ] **Step 2: Install them and verify.** Run `java -version` → output contains `21.`; `go version` → prints a version. Open a new shell if PATH is stale.
- [ ] **Step 3: Build packwiz.** Run `go install github.com/packwiz/packwiz@latest`; ensure `%USERPROFILE%\go\bin` is on PATH. Run `packwiz --help` → usage text.
- [ ] **Step 4: Init git and ignore build output.** `git init -b main`. `.gitignore` contains: `.run/`, `exports/`.
- [ ] **Step 5: Init the pack.**
  Run: `packwiz init --name "Create Modpack" --author "tbd" --version 0.1.0 --mc-version 1.21.1 --modloader neoforge --neoforge-latest`
  Expected: `pack.toml` contains `minecraft = "1.21.1"` and `neoforge = "21.1.`
- [ ] **Step 6: Verify.** Run `packwiz refresh` → exits 0.
- [ ] **Step 7: Commit** `docs/`, `.gitignore`, `pack.toml`, `index.toml` — `chore: initialize packwiz project for 1.21.1 NeoForge`

---

### Task 2: Server smoke harness with Create

**Files:**
- Create: `scripts/modpack-lib.ps1`, `scripts/smoke-server.ps1`, `server/server.properties`, `tests/expected-mods.txt`, `tests/forbidden-mods.txt`, `tests/server-checks.txt`
- Create (via packwiz): `mods/create.pw.toml`

**Interfaces:**
- Produces (`scripts/modpack-lib.ps1`, dot-sourced):
  - `Read-Lines([string]$Path) -> string[]` — non-empty lines not starting with `#`, trimmed.
  - `Get-ModIds([string]$ModsDir) -> string[]` — for each `*.jar`, opens it as zip, reads `META-INF/neoforge.mods.toml`, returns every `modId = "<id>"` value (unique, lowercase).
  - `Test-ModSet([string[]]$Installed, [string]$ExpectedFile, [string]$ForbiddenFile) -> string[]` — failure messages `missing mod <id>` / `forbidden mod <id>`; empty array = pass. Either file argument may be `$null` to skip that side (Task 7 calls it with `$null, 'tests/client-only-mods.txt'`).
- Produces (`scripts/smoke-server.ps1 [-KeepRunning] [-TimeoutSec 900]`): prints one `PASS: …` or `FAIL: …` line per check, exit code 0 if all pass else 1. With `-KeepRunning` the server stays up after checks (used by Task 7) and the script waits until the server process exits.
- Check file formats:
  - `tests/expected-mods.txt`, `tests/forbidden-mods.txt`: one modId per line.
  - `tests/server-checks.txt`: `<console command> => <expected substring>` or `@file <path relative to .run/server> => <expected substring>`.

- [ ] **Step 1: Write the check files.**
  - `tests/expected-mods.txt`: `create`
  - `tests/forbidden-mods.txt`: `waystones`, `easy_villagers`, `mca`, `valkyrienskies`, `vs_eureka`, `create_jetpack`, `ae2`, `refinedstorage`
  - `tests/server-checks.txt`: `locate structure #minecraft:village => The nearest`
  - `server/server.properties`: `pvp=false`, `level-seed=1234567890`, `online-mode=true`, `view-distance=10`, `simulation-distance=8`, `motd=Create Modpack (smoke)`
- [ ] **Step 2: Implement `scripts/modpack-lib.ps1`** with the three functions above (use `System.IO.Compression.ZipFile`).
- [ ] **Step 3: Implement `scripts/smoke-server.ps1`.** Sequence:
  1. `packwiz refresh`; start `packwiz serve` in the background; wait until `http://localhost:8080/pack.toml` answers.
  2. Cache in `.run/cache/`: `packwiz-installer-bootstrap.jar` from `https://github.com/packwiz/packwiz-installer-bootstrap/releases/latest/download/packwiz-installer-bootstrap.jar`, and the NeoForge installer for the version in `pack.toml` from `https://maven.neoforged.net/releases/net/neoforged/neoforge/<ver>/neoforge-<ver>-installer.jar`.
  3. If `.run/server` lacks that NeoForge version: `java -jar <installer> --installServer .run/server`.
  4. In `.run/server`: `java -jar <bootstrap> -g -s server http://localhost:8080/pack.toml`; write `eula.txt` (`eula=true`); copy `server/server.properties`; set `user_jvm_args.txt` to `-Xmx12G`; delete `world/` (every run uses a fresh world).
  5. Start `java @user_jvm_args.txt @libraries/net/neoforged/neoforge/<ver>/win_args.txt nogui` with redirected stdin/stdout; mirror stdout to `.run/server-smoke.log`. Wait for `Done (`; fail on process exit or timeout.
  6. For each server check: command lines go to stdin, then wait ≤ 60 s for the substring in output after that point; `@file` lines read the file.
  7. Run `Test-ModSet` on `.run/server/mods`.
  8. Unless `-KeepRunning`: send `stop`, wait for exit. Always stop `packwiz serve`.
- [ ] **Step 4: Run it to see it fail.** Run: `powershell -File scripts/smoke-server.ps1` → Expected: `FAIL: missing mod create`, exit 1. The server boots to `Done (` (vanilla NeoForge).
- [ ] **Step 5: Add Create.** `packwiz mr add create` → `mods/create.pw.toml` filename contains `6.0.10`.
- [ ] **Step 6: Run it to see it pass.** Expected: all `PASS`, exit 0.
- [ ] **Step 7: Commit** — `test: add server smoke harness; add Create 6.0.10`

---

### Task 3: Fixed Create mods

**Files:**
- Create (via packwiz): `mods/*.pw.toml` for Create Aeronautics (+ Simulated), Create: Numismatics, Create: Trading Floor, Steam 'n' Rails (NeoForge 1.21.1 port)
- Create: `docs/mods.md`
- Modify: `tests/expected-mods.txt`

**Interfaces:**
- Consumes: `scripts/smoke-server.ps1` (Task 2).
- Produces: `docs/mods.md` — the single mod register, one table per category, columns `Mod | Source (mr/cf + slug) | Side | Why | Status`. Status is `fixed` (spec-mandated), `approved` (owner-approved), or `dropped: <reason>`.

- [ ] **Step 1: Add the expected modIds** to `tests/expected-mods.txt`: `numismatics`, plus the modIds of Aeronautics, Simulated, Trading Floor and Steam 'n' Rails taken from their project pages (correct them from `Get-ModIds` output if wrong).
- [ ] **Step 2: Run the smoke test** → `FAIL: missing mod …` for each.
- [ ] **Step 3: Add the mods.** Modrinth slugs: `create-aeronautics`, `numismatics`, `create-trading-floor`, `create-steam-n-rails-1.21.1`. Accept packwiz's dependency prompts (Simulated etc.). Confirm Aeronautics filename ≥ `1.3.3`.
- [ ] **Step 4: Run the smoke test** → all `PASS`. If a mod fails to add or crashes the server, apply the fallback from Global Constraints and record it as `dropped: <reason>` in `docs/mods.md`.
- [ ] **Step 5: Write `docs/mods.md`** with these mods as `fixed`.
- [ ] **Step 6: Commit** — `feat: add fixed Create mods (Aeronautics, Numismatics, Trading Floor, Steam 'n' Rails)`

---

### Task 4: Curated addons, utilities and performance (owner checkpoint)

**Files:**
- Modify: `docs/mods.md`, `tests/expected-mods.txt`
- Create (via packwiz): `mods/*.pw.toml` for approved mods

**Interfaces:**
- Consumes: `docs/mods.md` format (Task 3), smoke harness (Task 2).

- [ ] **Step 1: Research candidates.** For each category — power & processing, logistics, trains (beyond Steam 'n' Rails), decoration & building, food production (Farmer's Delight + its Create integration), utilities, server performance — find Create 6.0.10 / NeoForge 1.21.1 builds. Apply spec 7.2 rules: maintained, one mod per niche, on theme, does not create money from nothing or trivially craft gate items, not on the forbidden list.
  Fixed picks for utilities (my call): JEI (Create's native recipe integration), Jade, Xaero's Minimap + Xaero's World Map (waypoint teleport must stay disabled for non-ops). Performance: ModernFix, FerriteCore.
- [ ] **Step 2: Write the candidates** into `docs/mods.md` with status `candidate`, each with a one-line why. Flag any CurseForge-only mod.
- [ ] **Step 3: Present the list to the owner** (in German, grouped by category) and wait for strikes/additions.
- [ ] **Step 4: Add expected modIds** for approved mods; run the smoke test → `FAIL: missing mod …`.
- [ ] **Step 5: Add approved mods** with packwiz; set status `approved` (or `dropped: <reason>`).
- [ ] **Step 6: Run the smoke test** → all `PASS`, no `forbidden mod` lines.
- [ ] **Step 7: Commit** — `feat: add curated Create addons, utilities and performance mods`

---

### Task 5: World generation

**Files:**
- Create (via packwiz): `mods/*.pw.toml` for Tectonic, Terralith, Lithostitched, CTOV, Towns and Towers, YUNG's API + YUNG's structure mods, Dungeons and Taverns
- Modify: `tests/expected-mods.txt`, `tests/server-checks.txt`, `docs/mods.md`

**Interfaces:**
- Consumes: smoke harness (Task 2).

- [ ] **Step 1: Write the failing checks.**
  - Expected modIds: `tectonic`, `terralith`, `lithostitched`, `ctov`, `t_and_t`, `yungsapi`, `nova_structures` and one per YUNG's mod added.
  - `tests/server-checks.txt`: one `locate structure <id> => The nearest` per structure mod (CTOV village, Towns and Towers village, each YUNG's mod, Dungeons and Taverns) and one `locate biome terralith:<id> => The nearest`. Take each `<id>` from the jar's `data/<ns>/worldgen/structure/` or `data/<ns>/worldgen/biome/` folder.
- [ ] **Step 2: Run the smoke test** → fails on missing mods and checks.
- [ ] **Step 3: Add the mods.** YUNG's set: Better Dungeons, Better Mineshafts, Better Strongholds, Better Desert Temples, Better Jungle Temples, Better Ocean Monuments, Better Witch Huts, Better Nether Fortresses, Better End Island. Not included: Create: Transcontinental (spec 7.3).
- [ ] **Step 4: Run the smoke test** → all `PASS`. A missing CTOV or Towns and Towers village is a conflict: keep CTOV, drop Towns and Towers, record it.
- [ ] **Step 5: Update `docs/mods.md`** (category World, status `fixed`).
- [ ] **Step 6: Commit** — `feat: add world generation (Tectonic, Terralith, CTOV, Towns and Towers, YUNG's, Dungeons and Taverns)`

---

### Task 6: Multiplayer basics

**Files:**
- Create (via packwiz): `mods/*.pw.toml` for FTB Library, FTB Teams, FTB Chunks
- Create: `defaultconfigs/ftbchunks-world.snbt`
- Modify: `tests/expected-mods.txt`, `tests/server-checks.txt`, `docs/mods.md`

**Interfaces:**
- Consumes: smoke harness (Task 2). Later plans add FTB Quests on top of FTB Teams.

- [ ] **Step 1: Write the failing checks.** Expected modIds `ftblibrary`, `ftbteams`, `ftbchunks`. Server check: `@file world/serverconfig/ftbchunks-world.snbt => max_force_loaded_chunks: 16`.
- [ ] **Step 2: Run the smoke test** → fails.
- [ ] **Step 3: Add the mods.** Boot once to generate `ftbchunks-world.snbt`, copy it to `defaultconfigs/`, set per-player `max_claimed_chunks: 250` and `max_force_loaded_chunks: 16` *(my call for 10 players; tune in Plan 4)*.
- [ ] **Step 4: Run the smoke test** → all `PASS`.
- [ ] **Step 5: Commit** — `feat: add FTB Teams and FTB Chunks with per-player limits`

---

### Task 7: Graphics, Distant Horizons and client join test

**Files:**
- Create (via packwiz): `mods/*.pw.toml` for Sodium, Iris, Iris & Oculus Flywheel Compat, Distant Horizons; `shaderpacks/*.pw.toml` for Complementary Reimagined and Complementary Unbound
- Create: `config/iris.properties`, `config/DistantHorizons.toml`, `tests/client-only-mods.txt`, `scripts/smoke-client.ps1`, `README.md`
- Modify: `scripts/smoke-server.ps1` (also checks client-only mods are absent), `tests/expected-mods.txt`, `docs/mods.md`

**Interfaces:**
- Consumes: `Get-ModIds`, `Read-Lines` (Task 2); `smoke-server.ps1 -KeepRunning`.
- Produces: `scripts/smoke-client.ps1` — ensures Prism instance `create-modpack-dev` exists (Minecraft 1.21.1, NeoForge version from `pack.toml`, pre-launch command `"$INST_JAVA" -jar packwiz-installer-bootstrap.jar http://localhost:8080/pack.toml` with the bootstrap jar in the instance's minecraft folder), launches it with `--server 127.0.0.1:25565`, and passes when `.run/server-smoke.log` shows `joined the game`; fails if the client log shows a crash or disconnect.

- [ ] **Step 1: Write the failing checks.**
  - Expected modIds (server): `distanthorizons`.
  - `tests/client-only-mods.txt`: `sodium`, `iris`, and the Flywheel compat modId. Server smoke now fails if any of these is installed on the server.
- [ ] **Step 2: Run the server smoke test** → `FAIL: missing mod distanthorizons`.
- [ ] **Step 3: Add the mods and shader packs.** Modrinth slugs: `sodium`, `iris`, `iris-flw-compat` (≥ 2.3.1), `distanthorizons` (3.x), `complementary-reimagined`, `complementary-unbound`. Verify sides: Sodium/Iris/compat `client`, Distant Horizons `both`.
- [ ] **Step 4: Run the server smoke test** → all `PASS`.
- [ ] **Step 5: Client defaults.** Launch the client once to generate configs, then commit as overrides: `config/iris.properties` with `enableShaders=false`; `config/DistantHorizons.toml` with LOD render radius 128 chunks and the second-lowest quality preset.
- [ ] **Step 6: Owner signs in to Prism** with their Microsoft account (the owner does this, never the agent).
- [ ] **Step 7: Join test.** Start `smoke-server.ps1 -KeepRunning` in the background, then run `scripts/smoke-client.ps1` → `PASS: joined`.
- [ ] **Step 8: Visual checklist** (owner, or agent via screenshots) on the joined server: enable Complementary Reimagined → a running water wheel with shafts and cogs renders normally (no white shapes) → a moving glued contraption renders lit → distant terrain LODs are visible beyond normal render distance. If shafts/cogs render white, add Flywheel OIT Fix and repeat.
- [ ] **Step 9: Write `README.md`:** how players install (Prism Launcher + pack URL, URL filled in Plan 4) and how developers run both smoke tests.
- [ ] **Step 10: Commit** — `feat: add shaders, Distant Horizons and client join test`

---

## Later plans (written after M1 lands, because they depend on which mods made it in)

- **M2 Economy** (spec 7.4): KubeJS, coin-priced trades, regional profiles per villager type, engineer profession, breeding disabled, engineer immovable, Trading Floor integration, bounty board, Guard Villagers, player shops.
- **M3 Progression** (spec 7.5, 7.6): LootJS loot injection by dungeon tier, boss mods (verified for 1.21.1), gate items and KubeJS recipe gates, FTB Quests chapters 1–3 (4–5 may follow after launch).
- **M4 Deployment & launch** (spec 7.8, 7.9): rented host update method, pack hosting URL, exports, JVM flags, Chunky pre-generation, Distant Horizons server settings, chunk-loading tuning.
