# Create Modpack — Design

**Date:** 2026-11-28
**Status:** Approved by owner 2026-11-28
**Working title:** none yet (pack name is open)

Items marked *(builder's call)* or *(my call)* were not explicitly decided by the owner; everything else was.

---

## 1. Intent

A Minecraft modpack for a group of friends playing **cooperatively on one dedicated server**. **Create** is the center of the pack. Around it:

- a **beautiful, large world** with impressive terrain and structures, big enough that **trains and Create Aeronautics** are the natural way to travel and haul goods;
- **villages that matter**: bigger, more varied, and economically valuable as trade partners;
- **dungeons that feed into Create** (Create parts in loot, boss drops unlock tech);
- **quests** that guide progression;
- an **economy** with one currency, used with villagers and between players.

The core idea: **factory, village and dungeon depend on each other.** The factory produces goods, villages buy them and sell key parts you cannot craft, dungeons and bosses drop what you need for the next tech tier. Distance between villages is what makes trains and airships worth building.

## 2. Goals

1. Latest official Create (6.0.10) with a broad, curated set of compatible Create addons.
2. Interlocked progression ("verzahnt"): normal recipes overall, but key items per tier come from exactly one source — dungeon, village trader, or Create processing.
3. Villages as real economic destinations: regional markets, a special engineer trader, automated trading via Create, contracts, guards.
4. Large, scenic world generation plus structure/dungeon mods, with Create items injected into loot tables.
5. A few big bosses that act as gates to the late tiers.
6. FTB Quests questline across five tiers, shared progress for the team.
7. Shaders and Distant Horizons, with Distant Horizons also running server-side.
8. A reproducible, versioned pack that the server and every player can update easily.

## 3. Non-goals

- **PvP or competition between players.** Everyone plays together.
- **Literally every Create addon.** Over a hundred exist for 1.21.1; many duplicate each other or conflict. The pack includes all addons that are compatible and fit the theme.
- **Expert-mode recipe overhaul** (every recipe rerouted through Create).
- **Minecraft versions newer than 1.21.1.** Only unofficial, experimental Create ports exist there.
- **Villager personality mods** (MCA and similar): heavy, conflict-prone, not about trade.
- **Auction house / global market mods.** Those serve strangers trading; this group trades through small shops.
- **RPG combat overhaul** (gear tiers, new combat system, many bosses).

## 4. Anti-goals (failure even if it technically works)

- Create becomes a side attraction next to combat or magic.
- Trading is optional — a player can ignore villages entirely and lose nothing.
- The world is so small or so connected that trains and airships are pointless.
- The server lags under load (big terrain + Aeronautics physics + many mods), making the shared world unpleasant.
- Progression grind frustrates the more casual players in the group.
- Redundant mods doing the same thing (three aircraft mods, duplicate ores, overlapping storage systems).

## 5. Constraints

- **Minecraft 1.21.1, NeoForge 21.1.x, Create 6.0.10.** Every mod must have a working build for this exact combination.
- **Create Aeronautics** 1.3.3 (requires **Simulated** as core dependency) is in the pack.
- **Group and server:** about **10 players, playing daily**, on a **rented server** (panel host, provider not yet named). Estimate **12–16 GB RAM** for the server process, strong single-thread CPU. World must be pre-generated.
- **Rented host:** the startup command and pre-start steps may not be under our control (see 7.9).
- **Client performance:** shaders + Distant Horizons + Create rendering are heavy; both must be optional and tunable per player.
- **Shader compatibility:** Create 6 renders through Flywheel. Shaders need *Iris & Oculus Flywheel Compat* (≥ 2.3.1, fixes Aeronautics/Sable). It is mutually incompatible with *Colorwheel* — use only the former.
- **Distribution licences:** some CurseForge mods forbid third-party distribution. packwiz handles them, but a Modrinth `.mrpack` cannot auto-download them. Prefer Modrinth sources where available.
- **Mod sides:** each mod must be correctly marked client / server / both so the server install stays lean.

## 6. Approaches considered

### 6.1 How the pack is built (tooling)

| | Approach | Trade-off |
|---|---|---|
| **A** ✅ | **packwiz project in a git repo.** Mod list, configs, KubeJS scripts, quests as text files. Exports to Modrinth and CurseForge formats. Server and Prism Launcher clients auto-update via packwiz-installer. | Everything editable and testable as files, full history, easy updates. Players should use Prism Launcher (or reinstall the exported pack per update). |
| B | Build by clicking in the CurseForge/Modrinth app. | Familiar UI, but no history, error-prone, mostly manual work for the owner. |
| C | Fork an existing pack (Expanded Realms, Create – Colony Craft, Wanderworks). | Fastest start, but inherits foreign quest/economy design that conflicts with ours; redistributing a modified fork needs the author's permission. |

**Chosen: A.** Quests, trade tables and recipes are files anyway; this lets them be written and checked directly.

### 6.2 Progression strictness

| | Approach | Trade-off |
|---|---|---|
| A | Quests as signposts only, vanilla recipes. | Low effort, but villages/dungeons become optional — contradicts the core wish. |
| **B** ✅ | **Interlocked.** Normal recipes, but each tier's key items come from one specific pillar. | Medium effort; the only option that makes trading indispensable. |
| C | Expert pack, nearly all recipes through Create. | Very high effort, frustrating for casual players. |

### 6.3 Combat weight

| | Approach | Trade-off |
|---|---|---|
| A | Adventure light: dungeons, vanilla combat. | Combat has no weight in progression. |
| B | RPG-heavy: many bosses, gear tiers, combat overhaul. | Competes with Create for the center. |
| **C** ✅ | **Bosses as gates:** dungeons as in A plus a few big bosses whose drops unlock tiers 4 and 5. | Combat matters without stealing focus. |

### 6.4 Player economy in a co-op group

| | Approach | Trade-off |
|---|---|---|
| A | Shared treasury, one team wallet, only group-vs-village trade. | Simple, but player-to-player trade disappears. |
| **B** ✅ | **Own wallets, shared goal.** Quests shared as a team, but each player has their own money and their own production domain; players buy from each other through small shops. | Trade between players becomes division of labor, not competition. |

## 7. Design

### 7.1 Platform

- Minecraft **1.21.1**, **NeoForge 21.1.x** (latest stable at build time), **Create 6.0.10**.
- Performance baseline mods (e.g. ModernFix, FerriteCore, Sodium for NeoForge) *(builder's call on exact set)*.

### 7.2 Create core and addons

**Fixed:** Create, Create Aeronautics + Simulated, Create: Numismatics, Create: Trading Floor, a Steam 'n' Rails build for NeoForge 1.21.1 (unofficial port; verify stability).

**Rest of the addon list: builder's call**, by these rules:
1. Has a build for Create 6.0.10 / NeoForge 1.21.1 and is maintained.
2. No functional overlap with something already in (pick one per niche: one aircraft system = Aeronautics, one extra rail system, one food integration, etc.).
3. Fits the theme (industry, logistics, trains, flight, trade, decoration, food production).
4. Doesn't break the interlocked progression (e.g. addons that create money from nothing, or trivially craft gate items, get dropped or their recipes adjusted).

The builder presents the candidate list grouped by category; the owner strikes or adds before it is final.

### 7.3 World

- **Terrain:** Tectonic + Terralith (with Lithostitched) for tall mountains, wide valleys, many biomes *(my call)*.
- **Structures & dungeons:** YUNG's structure mods, Dungeons and Taverns, plus further dungeon/structure mods at builder's call (rule: atmospheric, not overwhelming density, no structures that trivialize progression).
- **Villages:** ChoiceTheorem's Overhauled Village (CTOV) + Towns and Towers.
- **Not included:** Create: Transcontinental (pre-generated continental rail network) — it would take away the fun of building your own lines *(my call)*.
- **Pre-generation:** pre-generate a sizeable radius with Chunky before the group starts *(my call; radius builder's call based on server disk/CPU)*.

### 7.4 Economy

- **One currency:** Numismatics coins. Used with villagers and between players.
- **Villagers trade in coins instead of emeralds.** All vanilla and modded villager trades are re-priced in coins *(implementation builder's call — KubeJS/datapack or a trade-editing mod)*.
- **Regional markets:** each village type (by biome) has its own buy/sell profile. Example: desert villages pay well for ice and food, sell glass and sand; mountain villages sell ores, want tools. Goal: long-distance trade pays off, which justifies trains and airships. Price tables are the builder's call, tuned in playtesting.
- **Engineer trader:** new villager profession, only appears in large villages. Sells key items for progression tiers (see 7.5).
- **Automated trading:** Create: Trading Floor lets factories trade with villagers automatically (e.g. train delivers goods to a village station, Trading Floor sells, coins travel back).
- **Contracts / bounty board in villages:** e.g. "deliver 32 cogwheels" → coins. Mod choice is the builder's call (Bountiful availability on 1.21.1 NeoForge is unconfirmed; alternatives: another bounty mod, or FTB Quests repeatable quests).
- **Guards:** Guard Villagers (kev's 1.21.1 fork) so villages are defended and raids threaten your trade partners.
- **No villager breeding at all** (owner decision). Otherwise players breed traders at home and regional markets collapse.
  - Regional trade profiles are bound to the villager's type (biome of origin), not to where the villager currently stands *(my call)*.
  - Adult villagers may be transported, but it is laborious (e.g. by train). The **engineer trader cannot be moved** (no leashing, boats, minecarts or contraptions) *(my call)*.
  - **Curing zombie villagers stays allowed**; it is the only source of new villagers, so dead villagers can be replaced slowly *(my call)*.
  - Villager deaths are otherwise permanent, which makes defending villages matter.
- **Player-to-player trade:** each player has their own wallet. Trade happens through small shops: Create 6's own shop system (table cloths / stock keeper) and Numismatics vendors. No auction house.
- **Production domains are a social agreement**, not a game mechanic: no role system, no player-exclusive unlocks *(my call)*.

### 7.5 Progression

- **FTB Quests**, five chapters (tiers). **Quest progress is shared as one team** (FTB Teams). Coin rewards go to each player individually, so wallets fill for everyone *(my call)*.
- **Quest language:** German *(my call — the group speaks German)*. Scripts, comments and file names in English.
- **Tiers:**
  1. **Arrival** — basics, first Create machines (andesite age).
  2. **Brass & Mechanics** — first factory, first income.
  3. **Trains & Logistics** — connecting villages, long-distance trade.
  4. **Flight** — Create Aeronautics, unlocked by a boss drop.
  5. **Endgame** — large projects, hardest dungeons and bosses.
- **Gating rule:** recipes stay vanilla/Create default except for the few tier-gate items. Each tier transition requires key items, and each pillar must be needed at least once across the progression. Proposed mapping *(my call, to be tuned)*:
  - Tier 1 → 2: key item from the **engineer trader** (village).
  - Tier 2 → 3: key item from **dungeon loot**.
  - Tier 3 → 4: key item from a **boss drop**.
  - Tier 4 → 5: key items from **boss drop + engineer trader + Create processing**.
- **One-time vs. recurring (owner decision, hybrid):**
  - **Boss drops unlock once** for the whole team. Bosses do not need to be repeatable.
  - **Village goods are consumed continuously:** advanced machines need trader-only components in every craft (e.g. a precision bearing per airship engine). This keeps trade necessary after every tier change.
  - **Dungeons supply recurring materials** through their loot.
- Gate implementation: KubeJS recipe changes so the gated items require the key item. Concrete gate items per tier are the builder's call.
- **Pacing target:** about two months from start to endgame for a group playing daily *(my call; tune in playtesting)*.
- Early coin income: quest rewards give a starting boost until the factory runs.

### 7.6 Dungeons and combat

- Dungeon and structure loot tables get **Create items injected** (LootJS or KubeJS), scaled by dungeon difficulty: early dungeons → basic Create parts; harder ones → brass components, precision mechanisms, rare materials, tier key items.
- **A few big bosses** (roughly 2–4) whose drops are gate items for tiers 4 and 5. Candidate mods (e.g. L_Ender's Cataclysm) must be verified for 1.21.1 NeoForge; selection is the builder's call.
- No combat overhaul, no gear-tier system.

### 7.7 Graphics and view distance

- **Shaders:** Iris (NeoForge) + Sodium + Iris & Oculus Flywheel Compat (≥ 2.3.1). Add Flywheel OIT Fix only if shaft/cog rendering breaks in testing.
- **Two DH-compatible shader packs** bundled, **disabled by default** *(my call; which packs is builder's call)*.
- **Distant Horizons 3.x** on client **and** server. Server generates LODs and sends them to clients, so distant terrain is visible without having been there.
- Default client settings are conservative; players turn shaders and LOD distance up themselves.

### 7.8 Multiplayer

- PvP disabled.
- Land claims and chunk loading: needed so factories keep running when their owner is offline *(my call)*. FTB Chunks with sensible per-player limits is the default suggestion; exact mod and limits are the builder's call.
- One FTB team for the whole group (shared quest progress), individual wallets.

### 7.9 Repository and distribution

- This folder becomes a git repo with a packwiz project (`pack.toml`, `index.toml`, `mods/*.pw.toml`, `config/`, `kubejs/`, `config/ftbquests/`, `shaderpacks/`, `defaultconfigs/`).
- Exports: Modrinth `.mrpack` and CurseForge `.zip`.
- **Server:** preferred is installing and updating via packwiz-installer-bootstrap on start. If the rented host does not allow a custom startup/pre-start step, fall back to exporting a server file set and uploading it via SFTP per update. Which one depends on the host *(builder's call once the provider is known)*.
- **Clients:** Prism Launcher instance with packwiz-installer pre-launch hook → auto-update. Players without Prism import the exported pack.
- Hosting the packwiz files (so server/clients can fetch `pack.toml` by URL): builder's call (e.g. GitHub repo raw URL or GitHub Pages).

### 7.10 Verification fallback and launch order *(my call)*

- **Create 6.0.10 is never downgraded** to keep an addon. Newest Create was an explicit owner requirement.
- If a fixed mod fails verification: drop it and substitute the nearest alternative.
  - Trading Floor → another Create-villager automation addon (e.g. Create: Villager Commerce), else drop automated trading.
  - Steam 'n' Rails port → drop.
  - Guard Villagers fork → another guard mod, else drop.
  - CTOV vs Towns and Towers conflict → keep CTOV.
- **Launch order:** everything that affects world generation (terrain, structures, villages, dungeons, bosses) is final before pre-generation. Quest chapters 4–5 may ship after launch.

## 8. Left to the builder

- Final addon list (by the rules in 7.2), presented for owner veto.
- Further structure/dungeon mods (7.3), bounty mod (7.4), boss mods (7.6), claims/chunk-loading mod (7.8), shader packs (7.7), performance mods (7.1).
- All price tables, trade profiles per village type, engineer trader inventory.
- Concrete gate items per tier and quest content/texts.
- Server JVM flags, pre-generation radius, DH server settings.
- Where packwiz files are hosted.

## 9. Known risks

- **Unofficial ports** (Steam 'n' Rails, Guard Villagers fork) may lag behind Create updates.
- **Trading Floor** and **CTOV/Towns and Towers** compatibility with Create 6.0.10 / each other not yet verified.
- **Performance** of Aeronautics physics + DH server LOD generation + large terrain on one server.
- **Shader rendering** of Create contraptions depends on a third-party compat mod.
- **Re-pricing all villager trades in coins** touches every modded villager profession; new mods with villagers need their trades re-priced too.
- **No breeding** means villages can die out if defenses fail; zombie curing is the only refill. Watch this in playtesting.
- **10 daily players** on one rented server with Aeronautics and server-side Distant Horizons is the biggest performance risk; DH server generation may need throttling.
