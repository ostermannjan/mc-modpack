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
| Open Parties and Claims | mr `open-parties-and-claims` | both (client optional) | Land claims, parties, forceloading with per-player limits (250 claims, 16 forceloads); players can opt in to offline forceloading so factories keep running; claims show on Xaero's maps | fixed |
| FTB Library / Teams / Chunks | cf (CurseForge only) | both | Planned default for claims; replaced by Open Parties and Claims because packwiz cannot reach the CurseForge API from the dev machine. FTB Teams returns with FTB Quests in M3. | dropped: CurseForge API unreachable for packwiz; OPAC covers claims |

## Addons (owner-approved 2026-11-28)

Verified on Modrinth for NeoForge 1.21.1 on 2026-11-28. Owner approved all defaults plus Enchantment Industry, Track Map and Create - Xaero's map.

| Mod | Source | Side | Why | Status |
|---|---|---|---|---|
| Create Crafts & Additions | mr `createaddition` | both | Electricity <-> rotation, wires, rolling mill | approved |
| Create: Diesel Generators | mr `create-diesel-generators` | both | Oil, pumpjacks, fuel engines (combat turrets to be disabled in M3) | approved |
| Create: Metallurgy | mr `create-metallurgy` | both | Foundry, melting, alloying, better ore yield | approved |
| Create: Enchantment Industry | mr `create-enchantment-industry` | both | Industrial XP and enchanting (vanilla enchants) | approved |
| Create: Vintage (unofficial port) | mr `create-vintage-unofficial-port` | both | Extra processing machines | dropped: owner declined |
| Create: Connected | mr `create-connected` | both | QoL kinetic/logistics blocks | approved |
| Create Factory Logistics | mr `create_factory_logistics` | both | Fluids in the package network | approved |
| Create: Extra Gauges (+ Deployer API) | mr `extra-gauges` | both | More factory-panel gauges | approved |
| Create: Mobile Packages | mr `create-mobile-packages` | both | Drone delivery to players; bypasses trains/airships for freight | dropped: owner declined |
| Create Railways Navigator | mr `create-railways-navigator` | both | Route planner, better display boards | approved |
| Create Train Parts | mr `create-train-parts` | both | Crossing gates, train steps, sliding windows | approved |
| Create: Track Map (fork) | mr `create-track-map-unofficial-fork` | server | Live web map of trains; needs an extra port on the host | approved |
| Create: Train Perspective | mr `create-train-perspective` | client | Camera tilts with the train | dropped: owner declined |
| Create Deco | mr `create-deco` | both | Industrial block sets | approved |
| Create: Copycats+ | mr `copycats` | both | All copycat shapes | approved |
| Create: Framed | mr `create-framed` | both | Create-style windows and doors | approved |
| Create: Bits 'n' Bobs | mr `create-bits-n-bobs` | both | Chain drives, nixie boards, chairs | approved |
| Create Encased | mr `create-encased` | both | Encased shafts/cogs in all casings | approved |
| Create: Design n' Decor | mr `create-design-n-decor` | both | More factory deco | dropped: owner declined |
| Farmer's Delight | mr `farmers-delight` | both | Cooking and farming base | approved |
| Create: Central Kitchen | mr `create-central-kitchen` | both | Automates Farmer's Delight with Create | approved |
| Create: Integrated Farming | mr `create-integrated-farming` | both | Harvester, fishing net | approved |
| JEI | mr `jei` | both | Recipe viewer (Create integration) | approved |
| Jade | mr `jade` | both | Block info tooltip | approved |
| Xaero's Minimap + World Map | mr `xaeros-minimap`, `xaeros-world-map` | client | Maps; show OPAC claims | approved |
| Create - Xaero's map | mr `create-xaeros-map` | client | Airships on Xaero's maps | approved |
| AppleSkin | mr `appleskin` | both | Hunger/saturation display | approved |
| GraveStone Mod | mr `gravestone-mod` | both | Keeps items safe on death | approved |
| Simple Backups | mr `simple-backups` | server | Scheduled backups (skip if host backs up) | dropped: owner declined |
| ModernFix, FerriteCore | mr `modernfix`, `ferrite-core` | both | Load time and memory | approved |
| ImmediatelyFast | mr `immediatelyfast` | client | Faster UI/text rendering | approved |
| spark | mr `spark` | both | Lag profiler | approved |

Rejected in research: Create: New Age / Power Grid / TFMG / Create Nuclear (overlap with Crafts & Additions + Diesel), Slice & Dice (overlaps Central Kitchen), Create: Power Loader (overlaps OPAC forceloading), Hypertubes (competes with trains), Create Jetpack / Stuff 'N Additions (flight), Big Cannons (combat), AllTheLeaks (CurseForge only for now), Lithium/C2ME/ServerCore (risky with Sable, Tectonic, Distant Horizons).

Pulled in as dependencies: Create: Dragons Plus, Create: Deployer API, Kotlin for Forge, Azimuth API, Strut Your Stuff, MezzConfig, DragonLib (added by hand: Railways Navigator 0.10.1 requires DragonLib >= 3.0.28 but does not declare it).

Known harmless log noise: optional-compat loot tables/recipes for absent mods (Create Encased slicers, Create Deco placard, Factory Logistics chemical gauge/barrel packager), Sable physics tags for copycat catwalks, Struts client mixin skipped on the server. Track Map runs an HTTP server; the port must be opened on the host in M4.

## Deco, food, nature, animals (owner-approved 2026-11-28, batch 2)

| Mod | Source | Side | Why | Status |
|---|---|---|---|---|
| Supplementaries + Amendments (+ Moonlight) | mr `supplementaries`, `amendments` | both | Vanilla-style deco/utility blocks. Adds villager trades and a Red Merchant: re-price or disable in M2. | approved |
| Another Furniture | mr `another-furniture` | both | Chairs, tables, shelves, curtains | approved |
| Macaw's Roofs, Windows, Bridges, Paths and Pavings, Stairs | mr `macaws-*` | both | Roofs, windows, bridges, paths, railings | approved |
| Rechiseled + Rechiseled: Create (+ SuperMartijn642 libs, Fusion) | mr `rechiseled`, `rechiseled-create` | both (Fusion client) | Chiseled variants, Mechanical Chisel | approved |
| Every Compat | mr `every-compat` | both | Deco blocks for every wood type; limit modules if startup gets slow | approved |
| Create: Design n' Decor | mr `create-design-n-decor` | both | More factory deco | approved |
| ExtraDelight | mr `extradelight` | both | Oven, juicer, chiller, new crops; automated by Central Kitchen | approved |
| Brewin' and Chewin' | mr `brewin-and-chewin` | both | Kegs, drinks, cheese | approved |
| Ocean's Delight, My Nether's Delight, Ender's Delight | mr `oceans-delight`, `my-nethers-delight`, `enders-delight` | both | Ocean, Nether and End dishes | approved |
| Create: Garnished | mr `create-garnished` | both | Nut trees, Create food chains (worldgen) | approved |
| Create: Winery | mr `create-winery` | both | Grapes, automatable wine cellar (worldgen) | approved |
| Create Confectionery, Create Cafe, Create: Bitterballen | mr `create-confectionery`, `create-cafe`, `create-bitterballen` | both | Sweets, coffee/tea, snacks via Create | approved |
| Twigs | mr `twigs` | both | Ground cover, pebbles, shells (worldgen) | approved |
| Wilder Flowers | mr `wilder-flowers` | both | Wildflowers, clover (vanilla biome tags only; Terralith tag datapack later) | approved |
| Ecologics | mr `ecologics` | both | Palms, maple, walnut; penguins, squirrels. Adds wandering-trader trades: handle in M2. | approved |
| Critters and Companions (+ GeckoLib, Architectury, YACL) | mr `critters-and-companions` | both | Peaceful critters, many tameable | approved |
| Naturalist | mr `naturalist` | both | 47 real animals. Lions, alligators, hippos removed in `config/naturalist-server.toml`. | approved |
| Friends&Foes (+ Resourceful Lib) | mr `friends-and-foes-forge` | both | Mob-vote mobs. Beekeeper profession, Iceologer, Illusioner, Mauler, Wildfire and glare griefing off in `config/friendsandfoes.json`. | approved |
| Regions Unexplored | mr `regions-unexplored` | both | Extra biomes mixing with Terralith | dropped: owner declined |
| Croptopia (+ EpheroLib) | cf `croptopia` | both | ~60 crops, hundreds of recipes (some crops overlap ExtraDelight; tags unify most recipes) | approved |
| Croptopia Delight | mr `croptopia-delight` | both | Bridges Croptopia into Farmer's Delight, so the Create kitchen can use it | approved |

> CurseForge note: packwiz's CurseForge calls fail over HTTP/2 from the dev machine (connection reset). Run packwiz with `GODEBUG=http2client=0` for `cf add` / `update`.

## Graphics and view distance

| Mod | Source | Side | Why | Status |
|---|---|---|---|---|
| Sodium 0.8.13 (pinned) | mr `sodium` | client | Rendering performance; required by Iris. 0.8.14-beta crashes with Veil (inside Sable): keep pinned until Sable updates. | fixed |
| Iris | mr `iris` | client | Shader loader | fixed |
| Iris & Oculus Flywheel Compat | mr `iris-flw-compat` | client | Create/Aeronautics rendering with shaders | fixed |
| Distant Horizons 3.3 | mr `distanthorizons` | both | LOD terrain far beyond render distance; server generates and shares LODs | fixed |
| Complementary Reimagined + Unbound | mr shader packs | client | Two DH-compatible shader packs, shaders off by default | fixed |

## Economy (M2)

| Mod | Source | Side | Why | Status |
|---|---|---|---|---|
| KubeJS (+ Rhino, Better Advanced Tooltips) | mr `kubejs` | both | Scripts in `kubejs/`: coin pricing, villager rules, engineer. Web server disabled in `kubejs/config/web_server.json`. Rule: no script may hook events that fire during world generation (caused a deadlock); `tests/scan_structure_merchants.py` guards the one remaining path (structure merchants without preset offers). | fixed |
| MoreJS | mr `morejs` | both | Every merchant offer is converted to Numismatics coins with regional prices (`updateOffer`, on entity join for stored offers, before trading) | fixed |
| Bountiful (+ Kambrik), beta | mr `bountiful`, `kambrik` | both | Bounty boards in every CTOV village (not craftable, not breakable); Create objectives; coin rewards, emerald entries replaced (`config/bountiful/bountiful.json`) | fixed |
| Guard Villagers | mr `guard-villagers` | both | Village guards; player conversion of villagers disabled (no breeding = villagers are irreplaceable) | fixed |
| Wares, Guard Villagers (kev's fork) | – | – | Spec candidates | dropped: Wares has no 1.21.1 build; kev's fork is Fabric-only |

## Village life (owner-approved 2026-11-29)

| Mod | Source | Side | Why | Status |
|---|---|---|---|---|
| Fresh Animations + ETF + EMF | mr `fresh-animations` (RP), `entitytexturefeatures`, `entity-model-features` | client | Animated mobs: villagers blink, look at you, gesture | approved |
| VT Villager Variations for FA | mr `vt-villagervariations-for-freshanimations` (RP) | client | Varied villager faces and skin tones | approved |
| Vocal Villagers | mr `vvi` (RP) | client | 43 extra villager voice lines and work sounds | approved |
| Default Options (+ Balm) | mr `default-options` | client | Enables the three packs on first launch (`config/defaultoptions/options.txt`); players can turn them off | approved |
| Villager Names (+ Collective) | mr `villager-names-serilum` | both | Named villagers; German name list in `config/serilum/villagernames/customnames.txt` | approved |
| Random Village Names (+ Areas, client) | mr `random-village-names`, `areas` | both / client | Named villages with signs; German names, Collective names off | approved |
| Subtle Effects (+ Fzzy Config) | mr `subtle-effects` | client | Snoring villagers, sparks, smoke | approved |
| AmbientSounds (+ CreativeCore) | mr `ambientsounds` | client | Biome/time/weather ambience | approved |
| Smarter Farmers | mr `smarter-farmers-farmers-replant` | both | Farmers replant correctly, use modded crops | approved |
| Thief | mr `thief` | both | Villagers notice theft inside villages; reputation; coins accepted as gifts | approved |
| Visiting Villagers | mr `visiting-villagers` | both | Day visitors and travelling biome traders (coin-priced via MoreJS); baby visitors off | approved |
| Better Caravans | mr `better-caravans` | both | Caravans between villages; trades converted to coins in `kubejs/data/bettercaravans/caravan_trades/default.json` (loot still lists worthless emeralds) | approved |

## Progression (M3)

| Mod | Source | Side | Why | Status |
|---|---|---|---|---|
| FTB Quests, FTB Library, FTB Teams, FTB XMod Compat | cf `ftb-quests-forge`, `ftb-library-forge`, `ftb-teams-forge`, `ftb-xmod-compat` | both | Quest book (tiers 1-3, generated by `scripts/gen_quests.py`); FTB Teams is also OPAC's party system | fixed |
| LootJS | mr `lootjs` | both | Tiered Create loot in dungeon chests (`LootJS.lootTables` only: edits at load, no JS at roll time) | fixed |
| Bosses of Mass Destruction (+ CERBON's API, Cloth Config) | mr `bosses-of-mass-destruction-forge` | both | 4 bosses as tier gates (Night Lich -> sky compass; Obsidilith + Nether Gauntlet -> master seal). Table of Elevation removed (creative flight). Lich Towers also in snowy/cold modded biomes. | fixed |

## Quality of life (owner-approved 2026-12-01)

| Mod | Source | Side | Why | Status |
|---|---|---|---|---|
| Sophisticated Storage (+ Sophisticated Core) | mr `sophisticated-storage` | both | Upgradable chests and barrels; complements Create's stock-keeper network instead of replacing it | approved |
| Sophisticated Storage Create Integration | mr `sophisticated-storage-create-integration` | both | Sophisticated storage keeps working on contraptions and trains | approved |
| Sophisticated Backpacks | mr `sophisticated-backpacks` | both | Backpacks with the same upgrade system | approved |
| Sophisticated Backpacks Create Integration | mr `sophisticated-backpacks-create-integration` | both | Backpacks on contraptions | approved |
| Tree Harvester (Collective already present) | mr `tree-harvester` | server | Whole tree with one axe chop while sneaking, saplings replanted; owns tree felling (VeinMiner skips logs) | approved |
| VeinMiner (+ KotlinLangForge) | mr `veinminer` | both | Vein mining for ores. On every start it downloads unused copies of itself to `config/Veinminer/update` (1.5 MB, never loaded); 2.14.1 has no setting for it | approved |
| VeinMiner Enchantment | mr `veinminer-enchantment` | both | Vein mining only with the enchantment (table, librarians for coins, Create Enchantment Industry) | approved |
| Enchantment Descriptions (+ Bookshelf, Prickle) | mr `enchantment-descriptions` | client | Tooltip text for every enchantment | approved |

Not added: AE2, Refined Storage, Tom's Simple Storage (second storage network next to Create's); Apotheosis (RPG enchanting layer, spec non-goal).
