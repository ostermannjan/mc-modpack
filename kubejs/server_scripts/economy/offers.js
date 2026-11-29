// Every merchant offer is priced in Numismatics coins (spec 7.4: one currency). Emeralds are
// replaced with regional coin prices at three points, all on the server thread:
// - MoreJS updateOffer: offers created from trade listings (new villagers, level-ups).
// - EntityJoinLevelEvent: offers stored in NBT (structure merchants with preset offers,
//   cured zombie villagers, offers generated while a chunk was being saved at worldgen,
//   mods that set offers directly).
// - MoreJS playerStartTrading: backstop right before a player sees the trade screen.
// Known limit: MoreJS updateOffer also fires if a structure merchant WITHOUT preset offers is
// saved during world generation (offers are generated then, off the server thread). No
// installed structure does this; tests/scan_structure_merchants.py guards against new ones.
const EMERALD = 'minecraft:emerald'
const $OffersVillager = Java.loadClass('net.minecraft.world.entity.npc.Villager')
const $OffersMerchant = Java.loadClass('net.minecraft.world.entity.npc.AbstractVillager')

const isEmerald = stack => stack && !stack.empty && stack.id == EMERALD

function villagerTypeOf(merchant) {
  return merchant instanceof $OffersVillager ? String(merchant.getVillagerData().getType()) : 'minecraft:plains'
}

// Converts one offer in place. The villager buys goods when it pays emeralds and sells goods
// when it is paid emeralds.
function convertOffer(offer, type) {
  let first = offer.firstCost, second = offer.secondCost, output = offer.output
  if (!isEmerald(first) && !isEmerald(second) && !isEmerald(output)) return
  let buying = isEmerald(output)
  let goods = buying ? first.id : output.id
  let side = buying ? 'buy' : 'sell'
  let toCoins = stack => {
    let p = global.modpack.price(type, goods, side, stack.count)
    return Item.of(p.id, p.count)
  }
  if (isEmerald(first)) offer.firstCost = toCoins(first)
  if (isEmerald(second)) offer.secondCost = toCoins(second)
  if (buying) offer.output = toCoins(output)
}

function convertAllOffers(merchant) {
  let offers = merchant.getOffers(), type = villagerTypeOf(merchant), i
  for (i = 0; i < offers.size(); i++) convertOffer(offers.get(i), type)
}

MoreJS.updateOffer(event => {
  if (event.offer) convertOffer(event.offer, event.villager ? String(event.villagerData.type) : 'minecraft:plains')
})

NativeEvents.onEvent('net.neoforged.neoforge.event.entity.EntityJoinLevelEvent', event => {
  if (event.getLevel().isClientSide()) return
  let entity = event.getEntity()
  if (entity instanceof $OffersMerchant) convertAllOffers(entity)
})

MoreJS.playerStartTrading(event => {
  if (event.merchant instanceof $OffersMerchant) convertAllOffers(event.merchant)
})
