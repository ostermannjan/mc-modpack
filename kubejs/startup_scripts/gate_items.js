// Tier gate items (spec 7.5). Kept catalysts unlock a tier once for whoever holds them;
// consumed items create recurring demand for villages and dungeons.
// Textures: kubejs/assets/kubejs/textures/item/<id>.png, names: kubejs/assets/kubejs/lang.
StartupEvents.registry('item', event => {
  event.create('brass_blueprint').unstackable().rarity('uncommon')        // tier 1->2, engineer, kept
  event.create('rail_seal').rarity('uncommon')                            // tier 2->3, dungeons, consumed
  event.create('sky_compass').unstackable().rarity('epic').glow(true).fireResistant() // tier 3->4, boss, kept
  event.create('precision_bearing')                                       // tier 4 flight, engineer, consumed
  event.create('engineering_charter').unstackable().rarity('rare')        // tier 4->5, engineer, consumed
  event.create('master_seal').unstackable().rarity('epic').glow(true).fireResistant() // tier 4->5, kept
})
