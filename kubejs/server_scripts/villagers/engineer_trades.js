// Unemployed villagers may take the engineer workbench as their job site.
ServerEvents.tags('point_of_interest_type', event => {
  event.add('minecraft:acquirable_job_site', 'kubejs:engineer_workbench')
})

// Engineer stock (spec 7.5). Tier keys and consumed flight parts; prices are written in
// emeralds and converted to regional coin prices by economy/offers.js like every other trade.
const ENGINEER_STOCK = [
  [1, 'kubejs:brass_blueprint', 8],      // tier 1->2 key (kept)
  [2, 'create:electron_tube', 6],
  [3, 'kubejs:precision_bearing', 6],    // consumed in every propeller bearing
  [4, 'create:sturdy_sheet', 12],
  [5, 'kubejs:engineering_charter', 24]  // tier 4->5 key ingredient
]

MoreJS.villagerTrades(event => {
  ENGINEER_STOCK.forEach(([level, item, emeralds]) => {
    event.addTrade('kubejs:engineer', level, [Item.of('minecraft:emerald', emeralds)], Item.of(item))
      .maxUses(8)
      .villagerExperience(5 * level)
  })
})
