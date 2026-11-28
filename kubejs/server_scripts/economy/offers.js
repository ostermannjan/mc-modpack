// Every merchant offer (villagers, wandering trader, Supplementaries' Red Merchant) is priced
// in Numismatics coins: emeralds are replaced as the offer is created, using regional prices.
const EMERALD = 'minecraft:emerald'

MoreJS.updateOffer(event => {
  let offer = event.offer
  if (!offer) return
  let first = offer.firstCost
  let second = offer.secondCost
  let output = offer.output
  let isEm = stack => stack && !stack.empty && stack.id == EMERALD
  if (!isEm(first) && !isEm(second) && !isEm(output)) return

  let type = event.villager ? String(event.villagerData.type) : 'minecraft:plains'
  // The villager buys goods when it pays emeralds, and sells goods when it is paid emeralds.
  let buying = isEm(output)
  let goods = buying ? first.id : output.id
  let side = buying ? 'buy' : 'sell'
  let toCoins = stack => {
    let p = global.modpack.price(type, goods, side, stack.count)
    return Item.of(p.id, p.count)
  }
  if (isEm(first)) offer.firstCost = toCoins(first)
  if (isEm(second)) offer.secondCost = toCoins(second)
  if (isEm(output)) offer.output = toCoins(output)
})
