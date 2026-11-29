// The engineer (spec 7.4/7.5): a villager profession that sells progression key items and
// only exists in large villages. Its workbench cannot be broken, dropped or moved by Create.
StartupEvents.registry('block', event => {
  event.create('engineer_workbench')
    .woodSoundType() // texture defaults to kubejs:block/engineer_workbench
    .unbreakable()
    .noDrops()
    .tagBlock('create:non_movable')
    .tagBlock('minecraft:wither_immune')
    .tagBlock('minecraft:dragon_immune')
})

StartupEvents.registry('point_of_interest_type', event => {
  event.create('engineer_workbench')
    .block('kubejs:engineer_workbench')
    .maxTickets(1)
    .validRange(1)
})

StartupEvents.registry('villager_profession', event => {
  event.create('engineer')
    .poiType('kubejs:engineer_workbench')
    .workSound('minecraft:block.smithing_table.use')
})
