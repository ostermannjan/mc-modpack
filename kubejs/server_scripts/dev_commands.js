// Op-only /modpack command: exposes economy functions and world queries to the server
// console so the smoke tests (scripts/smoke-server.ps1) can assert them.
const $Registries = Java.loadClass('net.minecraft.core.registries.Registries')
const $BuiltInRegistries = Java.loadClass('net.minecraft.core.registries.BuiltInRegistries')
const $ResourceKey = Java.loadClass('net.minecraft.resources.ResourceKey')
const $VillagerType = Java.loadClass('net.minecraft.world.entity.npc.VillagerType')

ServerEvents.commandRegistry(event => {
  const { commands: Commands, arguments: Arguments } = event
  const say = (ctx, msg) => { ctx.source.sendSystemMessage(Text.of(msg)); return 1 }
  const isCoin = stack => !stack.empty && stack.hasTag('numismatics:coins')
  const isEmerald = stack => !stack.empty && stack.id == 'minecraft:emerald'

  event.register(Commands.literal('modpack')
    .requires(src => src.hasPermission(4))
    .then(Commands.literal('ping').executes(ctx => say(ctx, 'pong')))
    // modpack price <villager type> <item> <buy|sell> <emeralds>
    .then(Commands.literal('price')
      .then(Commands.argument('type', Arguments.RESOURCE_LOCATION.create(event))
        .then(Commands.argument('item', Arguments.RESOURCE_LOCATION.create(event))
          .then(Commands.argument('side', Arguments.WORD.create(event))
            .then(Commands.argument('emeralds', Arguments.INTEGER.create(event))
              .executes(ctx => {
                let p = global.modpack.price(
                  String(Arguments.RESOURCE_LOCATION.getResult(ctx, 'type')),
                  String(Arguments.RESOURCE_LOCATION.getResult(ctx, 'item')),
                  String(Arguments.WORD.getResult(ctx, 'side')),
                  Arguments.INTEGER.getResult(ctx, 'emeralds'))
                return say(ctx, `price: ${p.count} ${p.id}`)
              }))))))
    // modpack vtype <biome>: villager type a villager born in that biome gets
    .then(Commands.literal('vtype')
      .then(Commands.argument('biome', Arguments.RESOURCE_LOCATION.create(event))
        .executes(ctx => {
          try {
            let id = Arguments.RESOURCE_LOCATION.getResult(ctx, 'biome')
            let biomes = ctx.source.server.registryAccess().registryOrThrow($Registries.BIOME)
            let holder = biomes.getHolderOrThrow($ResourceKey.create($Registries.BIOME, id))
            let type = $VillagerType.byBiome(holder)
            return say(ctx, `vtype: ${$BuiltInRegistries.VILLAGER_TYPE.getKey(type)}`)
          } catch (e) {
            return say(ctx, `vtype error: ${e}`)
          }
        })))
    // modpack offers <merchant>: generates the offers and reports whether all are coin-priced
    .then(Commands.literal('offers')
      .then(Commands.argument('target', Arguments.ENTITY.create(event))
        .executes(ctx => {
          try {
            let offers = Arguments.ENTITY.getResult(ctx, 'target').getOffers()
            // Index loop with outer variables: Rhino keeps the first value of a const inside a loop.
            let n = offers.size(), em = 0, coin = 0, i, o, stacks
            for (i = 0; i < n; i++) {
              o = offers.get(i)
              stacks = [o.getCostA(), o.getCostB(), o.getResult()]
              if (stacks.some(isEmerald)) em++
              if (stacks.some(isCoin)) coin++
            }
            let verdict = n > 0 && em == 0 && coin == n ? 'all-coins' : 'has-non-coin'
            return say(ctx, `offers: ${n} emerald: ${em} coin: ${coin} ${verdict}`)
          } catch (e) {
            return say(ctx, `offers error: ${e}`)
          }
        }))))
})
