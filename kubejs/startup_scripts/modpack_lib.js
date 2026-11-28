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
// cheap: villager sells these at x0.75. ponytail: flat multipliers, tune in playtesting.
const PROFILES = {
  'minecraft:desert': { wants: ['minecraft:ice', 'minecraft:packed_ice', '#c:foods'],
    cheap: ['minecraft:sand', 'minecraft:sandstone', 'minecraft:glass', 'minecraft:cactus', '#minecraft:terracotta'] },
  'minecraft:snow': { wants: ['#c:foods', 'minecraft:coal', 'minecraft:charcoal', '#minecraft:wool'],
    cheap: ['minecraft:ice', 'minecraft:packed_ice', 'minecraft:spruce_log', 'minecraft:leather', '#minecraft:fishes'] },
  'minecraft:jungle': { wants: ['minecraft:iron_ingot', '#c:tools'],
    cheap: ['minecraft:cocoa_beans', 'minecraft:bamboo', 'minecraft:jungle_log', 'minecraft:melon_slice'] },
  'minecraft:taiga': { wants: ['#c:foods', 'minecraft:glass'],
    cheap: ['minecraft:spruce_log', 'minecraft:sweet_berries', 'minecraft:coal', 'minecraft:raw_iron', 'minecraft:raw_copper'] },
  'minecraft:swamp': { wants: ['#c:tools', 'minecraft:iron_ingot'],
    cheap: ['minecraft:clay_ball', 'minecraft:slime_ball', 'minecraft:lily_pad', 'minecraft:mud'] },
  'minecraft:savanna': { wants: ['minecraft:water_bucket', 'minecraft:glass', '#minecraft:logs'],
    cheap: ['minecraft:acacia_log', 'minecraft:leather', 'minecraft:beef'] },
  'minecraft:plains': { wants: ['minecraft:raw_iron', 'minecraft:raw_copper'],
    cheap: ['minecraft:wheat', 'minecraft:bread'] }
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
