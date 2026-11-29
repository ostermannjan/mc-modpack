// No villager breeding (spec 7.4): bred villagers would let players build trading halls at
// home and break the regional markets.
// Runs on EntityJoinLevelEvent (server thread only). Never hook events that fire during
// world generation (e.g. FinalizeSpawnEvent, structure placement): KubeJS calls from
// worldgen threads deadlocked the server.
const $BreedVillager = Java.loadClass('net.minecraft.world.entity.npc.Villager')
const $BreedZombieVillager = Java.loadClass('net.minecraft.world.entity.monster.ZombieVillager')

NativeEvents.onEvent('net.neoforged.neoforge.event.entity.EntityJoinLevelEvent', event => {
  if (event.getLevel().isClientSide()) return
  let entity = event.getEntity()
  if (!(entity instanceof $BreedVillager) || event.loadedFromDisk() || !entity.isBaby()) return
  // A cured baby zombie villager turns into a baby villager while the zombie still exists.
  let curing = event.getLevel().getEntitiesOfClass($BreedZombieVillager, entity.getBoundingBox().inflate(1),
    zombie => zombie.isConverting())
  if (curing.isEmpty()) event.setCanceled(true)
})
