// Tier gates (spec 7.5). Every gated item keeps its original shape plus its key:
// kept keys (blueprint, sky compass, master seal) unlock once for whoever holds them;
// consumed keys (rail seal, precision bearing) create recurring demand.
// All other recipes producing a gated item are removed, so the gate is the only way.
// Recipes with kept keys end in "_manual_only": Create's Mechanical Crafters (and factory
// auto-crafting) ignore remaining items and would destroy the key; Create skips such ids.
ServerEvents.recipes(event => {
  const gated = ['create:brass_hand', 'create:controls', 'simulated:physics_assembler', 'simulated:swivel_bearing',
    'aeronautics:propeller_bearing', 'aeronautics:gyroscopic_propeller_bearing', 'aeronautics:smart_propeller',
    'simulated:navigation_table', 'aeronautics:andesite_propeller', 'create:track_station']
  gated.forEach(item => event.remove({ output: item }))

  // Tier 1 -> 2: brass hands (deployers, mechanical arms) need the engineer's blueprint.
  event.shaped('create:brass_hand', [' A ', 'BBB', 'KB '],
    { A: 'create:andesite_alloy', B: '#c:plates/brass', K: 'kubejs:brass_blueprint' })
    .keepIngredient('kubejs:brass_blueprint').id('modpack:brass_hand_manual_only')

  // Tier 2 -> 3: every train needs controls, and every controls block a railway seal from a dungeon.
  event.shaped('create:controls', ['R', 'C', 'I'],
    { R: 'kubejs:rail_seal', C: 'create:railway_casing', I: 'create:precision_mechanism' })
    .id('modpack:controls')
  // Recurring village demand in the train age: every station pair needs an engineer's bearing.
  event.shapeless('2x create:track_station', ['create:railway_casing', 'minecraft:compass', 'kubejs:precision_bearing'])
    .id('modpack:track_station')

  // Tier 3 -> 4: the sky compass (Night Lich) unlocks physics contraptions: airships and vehicles.
  event.shaped('kubejs:sky_compass', [' A ', 'BCB', ' A '],
    { A: 'bosses_of_mass_destruction:ancient_anima', B: 'create:brass_sheet', C: 'minecraft:compass' })
    .id('modpack:sky_compass')
  event.shaped('simulated:physics_assembler', ['K  ', ' N ', 'ARA'],
    { K: 'kubejs:sky_compass', N: 'minecraft:lever', A: 'create:andesite_alloy', R: 'create:andesite_casing' })
    .keepIngredient('kubejs:sky_compass').id('modpack:physics_assembler_manual_only')
  event.shaped('simulated:swivel_bearing', ['KA ', ' B ', ' C '],
    { K: 'kubejs:sky_compass', A: '#minecraft:wooden_slabs', B: 'create:industrial_iron_block', C: 'create:cogwheel' })
    .keepIngredient('kubejs:sky_compass').id('modpack:swivel_bearing_manual_only')
  // Recurring village demand: every propeller bearing consumes an engineer's precision bearing.
  event.shaped('aeronautics:propeller_bearing', [' A ', 'PS ', ' B '],
    { A: '#minecraft:wooden_slabs', P: 'kubejs:precision_bearing', S: '#c:plates/iron', B: 'create:brass_casing' })
    .id('modpack:propeller_bearing')
  // Small propellers spin on their own (no bearing); they need a precision bearing too.
  // Wooden propellers are only reachable by converting an andesite one.
  event.shaped('aeronautics:andesite_propeller', ['PB', 'C ', 'S '],
    { P: 'create:propeller', B: 'kubejs:precision_bearing', C: '#minecraft:wooden_slabs', S: 'create:shaft' })
    .id('modpack:andesite_propeller')

  // Tier 4 -> 5: two boss drops, the engineer's charter and Create processing make the master seal.
  event.custom({
    type: 'create:mechanical_crafting', accept_mirrored: false, category: 'misc', show_notification: false,
    pattern: [' O ', 'CSB', ' S '],
    key: {
      O: { item: 'bosses_of_mass_destruction:obsidian_heart' },
      B: { item: 'bosses_of_mass_destruction:blazing_eye' },
      C: { item: 'kubejs:engineering_charter' },
      S: { item: 'create:sturdy_sheet' }
    },
    result: { id: 'kubejs:master_seal', count: 1 }
  }).id('modpack:master_seal')
  event.shaped('aeronautics:gyroscopic_propeller_bearing', ['KA ', ' G ', ' B '],
    { K: 'kubejs:master_seal', A: '#minecraft:wooden_slabs', G: 'simulated:gyroscopic_mechanism', B: 'create:brass_casing' })
    .keepIngredient('kubejs:master_seal').id('modpack:gyroscopic_propeller_bearing_manual_only')
  event.shaped('2x aeronautics:smart_propeller', ['PK', 'G ', 'B '],
    { K: 'kubejs:master_seal', P: 'create:propeller', G: 'simulated:gyroscopic_mechanism', B: 'create:brass_casing' })
    .keepIngredient('kubejs:master_seal').id('modpack:smart_propeller_manual_only')
  event.shaped('simulated:navigation_table', ['SK', 'P ', 'B '],
    { K: 'kubejs:master_seal', S: 'create:brass_sheet', P: 'create:precision_mechanism', B: 'create:brass_casing' })
    .keepIngredient('kubejs:master_seal').id('modpack:navigation_table_manual_only')
})
