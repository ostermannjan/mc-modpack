// Unemployed villagers may take the engineer workbench as their job site.
ServerEvents.tags('point_of_interest_type', event => {
  event.add('minecraft:acquirable_job_site', 'kubejs:engineer_workbench')
})

// Placeholder stock until M3 adds the tier gate items. Prices are written in emeralds and
// converted to regional coin prices by economy/offers.js like every other trade.
const ENGINEER_STOCK = [
  [1, 'create:brass_ingot', 4],
  [2, 'create:electron_tube', 6],
  [3, 'create:precision_mechanism', 10],
  [4, 'create:sturdy_sheet', 12],
  [5, 'create:blaze_cake', 16]
]

MoreJS.villagerTrades(event => {
  ENGINEER_STOCK.forEach(([level, item, emeralds]) => {
    event.addTrade('kubejs:engineer', level, [Item.of('minecraft:emerald', emeralds)], Item.of(item))
      .maxUses(8)
      .villagerExperience(5 * level)
  })
})
