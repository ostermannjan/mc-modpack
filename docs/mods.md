# Mod register

Single source of truth for what is in the pack and why. Status: `fixed` (spec-mandated), `approved` (owner-approved), `candidate` (awaiting owner), `dropped: <reason>`.

## Create core

| Mod | Source | Side | Why | Status |
|---|---|---|---|---|
| Create 6.0.10 | mr `create` | both | Center of the pack | fixed |
| Create Aeronautics 1.3.3 (bundles Simulated, Offroad) | mr `create-aeronautics` | both | Airships for long-distance travel and freight | fixed |
| Sable | mr `sable` (dependency of Aeronautics) | both | Physics backend required by Aeronautics | fixed |
| Create: Numismatics | mr `numismatics` | both | The one currency for villagers and players | fixed |
| Create: Trading Floor | mr `create-trading-floor` | both | Factories trade with villagers automatically | fixed |
| Steam 'n' Rails (NeoForge port, beta) | mr `create-steam-n-rails-1.21.1` | both | More track types, couplers, train options. Logs ~270 harmless loot-table errors for absent optional mods (Biomes O' Plenty tracks). | fixed |

## World

| Mod | Source | Side | Why | Status |
|---|---|---|---|---|
| Tectonic | mr `tectonic` | both | Tall mountains, wide valleys: distances worth a train or airship | fixed |
| Terralith | mr `terralith` | both | Many new biomes | fixed |
| Lithostitched | mr `lithostitched` | both | Worldgen compatibility layer (needed by CTOV, Tectonic) | fixed |
| ChoiceTheorem's Overhauled Village | mr `ct-overhaul-village` | both | Bigger villages per biome | fixed |
| Towns and Towers (+ Cristel Lib) | mr `towns-and-towers` | both | More village and outpost variants | fixed |
| YUNG's API + Better Dungeons, Mineshafts, Strongholds, Desert Temples, Jungle Temples, Ocean Monuments, Witch Huts, Nether Fortresses, End Island | mr `yungs-*` | both | Atmospheric overhauls of vanilla structures | fixed |
| Dungeons and Taverns | mr `dungeons-and-taverns` | both | New dungeons, taverns, ruins. Logs a few harmless errors for absent optional mods (Wares loot tables, advancements). | fixed |

## Multiplayer

| Mod | Source | Side | Why | Status |
|---|---|---|---|---|
| Open Parties and Claims | mr `open-parties-and-claims` | both (client optional) | Land claims, parties, forceloading with per-player limits (250 claims, 16 forceloads); claims show on Xaero's maps | fixed |
| FTB Library / Teams / Chunks | cf (CurseForge only) | both | Planned default for claims; replaced by Open Parties and Claims because packwiz cannot reach the CurseForge API from the dev machine. FTB Teams returns with FTB Quests in M3. | dropped: CurseForge API unreachable for packwiz; OPAC covers claims |
