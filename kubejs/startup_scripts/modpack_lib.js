// Shared namespace for pure helper functions used by server scripts.
// KubeJS 7 only allows assigning 'global' in startup scripts.
global.modpack = {}

// Numismatics coins and their value in spurs. 1 emerald = 1 bevel = 8 spurs.
const DEN = [['numismatics:sun', 4096], ['numismatics:crown', 512], ['numismatics:cog', 64],
  ['numismatics:sprocket', 16], ['numismatics:bevel', 8], ['numismatics:spur', 1]]
const SPURS_PER_EMERALD = 8

// Single-denomination price (the trade screen does not make change), count 1..64.
// Note: Rhino keeps the first value of a `const` declared inside a loop body, so loop
// variables here are declared outside the loops.
function coinsFor(spurs) {
  spurs = Math.max(1, Math.round(spurs))
  let i, v, count, err
  for (i = 0; i < DEN.length; i++) {
    v = DEN[i][1]
    if (spurs % v == 0 && spurs / v <= 64) return { id: DEN[i][0], count: spurs / v }
  }
  // No exact single-coin price: the representable price closest to `spurs` (ties -> larger coin).
  let best = { id: 'numismatics:sun', count: 64 }
  let bestErr = Number.MAX_VALUE
  for (i = 0; i < DEN.length; i++) {
    v = DEN[i][1]
    count = Math.max(1, Math.round(spurs / v))
    if (count > 64) continue
    err = Math.abs(count * v - spurs)
    if (err < bestErr) { best = { id: DEN[i][0], count: count }; bestErr = err }
  }
  return best
}

// Regional markets by villager type. wants: villager buys these and pays x1.5.
// cheap: villager sells these at x0.75. Entries target goods vanilla villagers actually trade
// (prices only change on existing offers). ponytail: flat multipliers, tune in playtesting.
const PROFILES = {
  'minecraft:desert': { wants: ['#c:crops', '#minecraft:fishes', 'minecraft:glass_bottle', 'minecraft:melon', 'minecraft:pumpkin'],
    cheap: ['#minecraft:terracotta', '#c:glazed_terracottas', 'minecraft:bricks', 'minecraft:glass'] },
  'minecraft:snow': { wants: ['minecraft:coal', '#minecraft:wool', '#c:foods'],
    cheap: ['#minecraft:fishes', 'minecraft:campfire', 'minecraft:lantern', 'minecraft:leather_helmet', 'minecraft:leather_chestplate',
      'minecraft:leather_leggings', 'minecraft:leather_boots'] },
  'minecraft:jungle': { wants: ['minecraft:iron_ingot', 'minecraft:coal', 'minecraft:string'],
    cheap: ['minecraft:cookie', 'minecraft:apple', 'minecraft:arrow', 'minecraft:glistering_melon_slice'] },
  'minecraft:taiga': { wants: ['#c:foods', 'minecraft:glass_pane', 'minecraft:paper'],
    cheap: ['minecraft:campfire', 'minecraft:lantern', 'minecraft:bookshelf', 'minecraft:map'] },
  'minecraft:swamp': { wants: ['minecraft:iron_ingot', 'minecraft:flint', 'minecraft:string', 'minecraft:rotten_flesh'],
    cheap: ['minecraft:redstone', 'minecraft:lapis_lazuli', 'minecraft:glowstone', 'minecraft:experience_bottle'] },
  'minecraft:savanna': { wants: ['minecraft:leather', 'minecraft:rabbit_hide', 'minecraft:beef', 'minecraft:mutton'],
    cheap: ['minecraft:saddle', 'minecraft:leather_horse_armor'] },
  'minecraft:plains': { wants: ['minecraft:diamond', 'minecraft:gold_ingot'],
    cheap: ['minecraft:bread', 'minecraft:pumpkin_pie', 'minecraft:cake'] }
}

function matches(entry, itemId) {
  return Ingredient.of(entry).test(Item.of(itemId))
}

// side 'buy': the villager buys itemId and pays coins; 'sell': the villager sells itemId for coins.
function price(villagerType, itemId, side, emeralds) {
  const type = String(villagerType).indexOf(':') < 0 ? 'minecraft:' + villagerType : String(villagerType)
  const profile = PROFILES[type]
  let mult = 1
  if (profile) {
    if (side == 'buy' && profile.wants.some(e => matches(e, itemId))) mult = 1.5
    if (side == 'sell' && profile.cheap.some(e => matches(e, itemId))) mult = 0.75
  }
  return coinsFor(emeralds * SPURS_PER_EMERALD * mult)
}

global.modpack.coinsFor = coinsFor
global.modpack.price = price
global.modpack.PROFILES = PROFILES
