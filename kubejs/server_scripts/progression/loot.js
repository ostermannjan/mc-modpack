// Tiered Create loot in dungeon chests (spec 7.6): early dungeons feed the andesite age,
// mid dungeons brass and railway seals (tier 2 -> 3 key), hard dungeons precision parts.
// LootJS.lootTables edits the table data once at datapack load; nothing runs when a chest
// rolls (LootJS modifiers/onDrop would run JS on whatever thread rolls the table).
const EARLY_TABLES = /^(betterdungeons:.*|nova_structures:chests\/(dungeon_[1-3]|food_supply|mining_supply|water_supply|firewatch_tower|badland_miner_outpost.*|hamlet\/.*|village\/.*)|minecraft:chests\/abandoned_mineshaft)$/
const MID_TABLES = /^(nova_structures:chests\/(dungeon_[4-7]|illager_.*|pillager_outpost_treasure|stray_fort_.*|ruin_loot_master|undead_crypts_grave|bunker_altar|mangrove_witchhud|desert_ruins\/.*|jungle_ruins\/.*|conduit_ruin\/.*|creeping_crypt\/.*|shrine\/.*|witch_villa\/.*|toxic_lair\/.*)|better(deserttemples|jungletemples|witchhuts):chests\/.*)$/
const HARD_TABLES = /^(better(strongholds|fortresses|oceanmonuments):chests\/.*|nova_structures:chests\/(end_castle|end_lighthouse|lone_citadel|nether_keep|nether_port|nether_skeleton_tower|piglin_camp|piglin_donjon|piglin_outstation|trident_trial_monument)\/.*)$/

LootJS.lootTables(event => {
  event.modifyLootTables(EARLY_TABLES).createPool(pool => {
    pool.rolls(1)
    pool.addEntry(LootEntry.of('create:andesite_alloy', [4, 12]).withWeight(35))
    pool.addEntry(LootEntry.of('create:cogwheel', [2, 6]).withWeight(20))
    pool.addEntry(LootEntry.of('create:zinc_nugget', [4, 12]).withWeight(25))
    pool.addEntry(LootEntry.of('create:copper_sheet', [1, 4]).withWeight(10))
    pool.addEntry(LootEntry.empty().withWeight(10))
  })
  event.modifyLootTables(MID_TABLES).createPool(pool => {
    pool.rolls(1)
    pool.addEntry(LootEntry.of('kubejs:rail_seal').withWeight(15))
    pool.addEntry(LootEntry.of('create:brass_ingot', [2, 6]).withWeight(30))
    pool.addEntry(LootEntry.of('create:electron_tube', [1, 3]).withWeight(15))
    pool.addEntry(LootEntry.empty().withWeight(40))
  })
  event.modifyLootTables(HARD_TABLES).createPool(pool => {
    pool.rolls(1)
    pool.addEntry(LootEntry.of('kubejs:rail_seal').withWeight(35))
    pool.addEntry(LootEntry.of('create:precision_mechanism', [1, 2]).withWeight(25))
    pool.addEntry(LootEntry.of('create:sturdy_sheet', [1, 3]).withWeight(15))
    pool.addEntry(LootEntry.empty().withWeight(25))
  })
})
