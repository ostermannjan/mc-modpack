// Op-only /modpack command: exposes economy functions and world queries to the server
// console so the smoke tests (scripts/smoke-server.ps1) can assert them.
const $Registries = Java.loadClass('net.minecraft.core.registries.Registries')
const $BuiltInRegistries = Java.loadClass('net.minecraft.core.registries.BuiltInRegistries')
const $ResourceKey = Java.loadClass('net.minecraft.resources.ResourceKey')
const $VillagerType = Java.loadClass('net.minecraft.world.entity.npc.VillagerType')
const $BlockPos = Java.loadClass('net.minecraft.core.BlockPos')
const $HolderSet = Java.loadClass('net.minecraft.core.HolderSet')
const $LootParamsBuilder = Java.loadClass('net.minecraft.world.level.storage.loot.LootParams$Builder')
const $LootContextParams = Java.loadClass('net.minecraft.world.level.storage.loot.parameters.LootContextParams')
const $LootContextParamSets = Java.loadClass('net.minecraft.world.level.storage.loot.parameters.LootContextParamSets')
const $Occupancy = Java.loadClass('net.minecraft.world.entity.ai.village.poi.PoiManager$Occupancy')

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
    // modpack poi <poi type> <x> <z> <radius>: number of registered POIs of that type
    .then(Commands.literal('poi')
      .then(Commands.argument('type', Arguments.RESOURCE_LOCATION.create(event))
        .then(Commands.argument('x', Arguments.INTEGER.create(event))
          .then(Commands.argument('z', Arguments.INTEGER.create(event))
            .then(Commands.argument('radius', Arguments.INTEGER.create(event))
              .executes(ctx => {
                try {
                  let type = String(Arguments.RESOURCE_LOCATION.getResult(ctx, 'type'))
                  let level = ctx.source.level
                  let x = Arguments.INTEGER.getResult(ctx, 'x'), z = Arguments.INTEGER.getResult(ctx, 'z')
                  let radius = Arguments.INTEGER.getResult(ctx, 'radius')
                  // POIs are indexed by full block position; scan the whole height at x/z.
                  let center = $BlockPos.containing(x, 64, z)
                  let n = level.getPoiManager().getInRange(
                    holder => String(holder.unwrapKey().get().location()) == type,
                    center, radius + 400, $Occupancy.ANY)
                    .filter(p => Math.abs(p.getPos().getX() - x) <= radius && Math.abs(p.getPos().getZ() - z) <= radius)
                    .count()
                  return say(ctx, `poi: ${n}`)
                } catch (e) {
                  return say(ctx, `poi error: ${e}`)
                }
              }))))))
    // modpack be <block> <x> <z> <radius>: block entities of that block in the area
    .then(Commands.literal('be')
      .then(Commands.argument('block', Arguments.RESOURCE_LOCATION.create(event))
        .then(Commands.argument('x', Arguments.INTEGER.create(event))
          .then(Commands.argument('z', Arguments.INTEGER.create(event))
            .then(Commands.argument('radius', Arguments.INTEGER.create(event))
              .executes(ctx => {
                try {
                  let id = String(Arguments.RESOURCE_LOCATION.getResult(ctx, 'block'))
                  let level = ctx.source.level
                  let x = Arguments.INTEGER.getResult(ctx, 'x'), z = Arguments.INTEGER.getResult(ctx, 'z')
                  let r = Arguments.INTEGER.getResult(ctx, 'radius')
                  let n = 0, cx, cz, it, be
                  for (cx = (x - r) >> 4; cx <= (x + r) >> 4; cx++) {
                    for (cz = (z - r) >> 4; cz <= (z + r) >> 4; cz++) {
                      it = level.getChunk(cx, cz).getBlockEntities().values().iterator()
                      while (it.hasNext()) {
                        be = it.next()
                        if (String($BuiltInRegistries.BLOCK.getKey(be.getBlockState().getBlock())) == id) n++
                      }
                    }
                  }
                  return say(ctx, `be: ${n} ${n > 0 ? 'present' : 'absent'}`)
                } catch (e) {
                  return say(ctx, `be error: ${e}`)
                }
              }))))))
    // modpack offerlist <merchant>: every offer as "<cost> x<n> -> <count> <result>"
    .then(Commands.literal('offerlist')
      .then(Commands.argument('target', Arguments.ENTITY.create(event))
        .executes(ctx => {
          try {
            let offers = Arguments.ENTITY.getResult(ctx, 'target').getOffers(), parts = [], i, o
            for (i = 0; i < offers.size(); i++) {
              o = offers.get(i)
              parts.push(`${o.getCostA().id} x${o.getCostA().count} -> ${o.getResult().count} ${o.getResult().id}`)
            }
            return say(ctx, `offerlist: ${parts.join(' | ')}`)
          } catch (e) {
            return say(ctx, `offerlist error: ${e}`)
          }
        })))
    // modpack recipe <id>: whether a recipe with that id is loaded
    .then(Commands.literal('recipe')
      .then(Commands.argument('id', Arguments.RESOURCE_LOCATION.create(event))
        .executes(ctx => {
          let present = ctx.source.server.getRecipeManager().byKey(Arguments.RESOURCE_LOCATION.getResult(ctx, 'id')).isPresent()
          return say(ctx, `recipe: ${present ? 'present' : 'absent'}`)
        })))
    // modpack locatefar <structure>: nearest structure within 200 chunks of the command source
    .then(Commands.literal('locatefar')
      .then(Commands.argument('structure', Arguments.RESOURCE_LOCATION.create(event))
        .executes(ctx => {
          try {
            let level = ctx.source.level
            let registry = level.registryAccess().registryOrThrow($Registries.STRUCTURE)
            let holder = registry['getHolder(net.minecraft.resources.ResourceKey)']($ResourceKey.create($Registries.STRUCTURE, Arguments.RESOURCE_LOCATION.getResult(ctx, 'structure')))
            if (!holder.isPresent()) return say(ctx, 'locatefar: unknown structure')
            let found = level.getChunkSource().getGenerator().findNearestMapStructure(level,
              $HolderSet['direct(java.util.List)']([holder.get()]), $BlockPos.containing(ctx.source.position), 200, false)
            return say(ctx, found == null ? 'locatefar: none' : `locatefar: found ${found.getFirst().getX()} ${found.getFirst().getZ()}`)
          } catch (e) {
            return say(ctx, `locatefar error: ${e}`)
          }
        })))
    // modpack recipesfor <item>: every loaded recipe whose result is the item
    .then(Commands.literal('recipesfor')
      .then(Commands.argument('item', Arguments.RESOURCE_LOCATION.create(event))
        .executes(ctx => {
          try {
            let item = String(Arguments.RESOURCE_LOCATION.getResult(ctx, 'item'))
            let access = ctx.source.server.registryAccess(), ids = [], it, holder, result
            it = ctx.source.server.getRecipeManager().getRecipes().iterator()
            while (it.hasNext()) {
              holder = it.next()
              result = holder.value().getResultItem(access)
              if (!result.empty && String(result.id) == item) ids.push(String(holder.id()))
            }
            return say(ctx, `recipesfor: ${ids.length} ${ids.join(' ')}`)
          } catch (e) {
            return say(ctx, `recipesfor error: ${e}`)
          }
        })))
    // modpack inputs <recipe>: distinct items accepted by the recipe's ingredients
    .then(Commands.literal('inputs')
      .then(Commands.argument('id', Arguments.RESOURCE_LOCATION.create(event))
        .executes(ctx => {
          try {
            let holder = ctx.source.server.getRecipeManager().byKey(Arguments.RESOURCE_LOCATION.getResult(ctx, 'id'))
            if (!holder.isPresent()) return say(ctx, 'inputs: no such recipe')
            // KubeJS exposes an ingredient's matching item ids as itemIds (IngredientKJS).
            let seen = {}, ings = holder.get().value().getIngredients(), i, it
            for (i = 0; i < ings.size(); i++) {
              it = ings.get(i).itemIds.iterator()
              while (it.hasNext()) seen[String(it.next())] = true
            }
            return say(ctx, `inputs: ${Object.keys(seen).sort().join(' ')}`)
          } catch (e) {
            return say(ctx, `inputs error: ${e}`)
          }
        })))
    // modpack loot <table> <rolls> <item>: rolls a chest table with fixed seeds, counts hits
    .then(Commands.literal('loot')
      .then(Commands.argument('table', Arguments.RESOURCE_LOCATION.create(event))
        .then(Commands.argument('rolls', Arguments.INTEGER.create(event))
          .then(Commands.argument('item', Arguments.RESOURCE_LOCATION.create(event))
            .executes(ctx => {
              try {
                let server = ctx.source.server, level = ctx.source.level
                let item = String(Arguments.RESOURCE_LOCATION.getResult(ctx, 'item'))
                let rolls = Arguments.INTEGER.getResult(ctx, 'rolls')
                let table = server.reloadableRegistries().getLootTable(
                  $ResourceKey.create($Registries.LOOT_TABLE, Arguments.RESOURCE_LOCATION.getResult(ctx, 'table')))
                let params = new $LootParamsBuilder(level).withParameter($LootContextParams.ORIGIN, ctx.source.position)
                  .create($LootContextParamSets.CHEST)
                let hits = 0, i, j, items
                for (i = 0; i < rolls; i++) {
                  items = table['getRandomItems(net.minecraft.world.level.storage.loot.LootParams,long)'](params, 1000 + i)
                  for (j = 0; j < items.size(); j++) if (String(items.get(j).id) == item) { hits++; break }
                }
                return say(ctx, `loot: ${item} ${hits}/${rolls} ${hits > 0 ? 'present' : 'absent'}`)
              } catch (e) {
                return say(ctx, `loot error: ${e}`)
              }
            })))))
    // modpack quests: chapters and quests FTB Quests has loaded on the server
    .then(Commands.literal('quests')
      .executes(ctx => {
        try {
          let file = Java.loadClass('dev.ftb.mods.ftbquests.quest.ServerQuestFile').INSTANCE
          let chapters = file.getAllChapters(), quests = 0, i
          for (i = 0; i < chapters.size(); i++) quests += chapters.get(i).getQuests().size()
          return say(ctx, `quests: ${chapters.size()} chapters ${quests} quests`)
        } catch (e) {
          return say(ctx, `quests error: ${e}`)
        }
      }))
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
