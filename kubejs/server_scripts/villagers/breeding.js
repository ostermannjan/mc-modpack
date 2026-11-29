// No villager breeding (spec 7.4): bred villagers would let players build trading halls at
// home and break the regional markets.
// Detects breeding exactly: VillagerMakeLove.breed sets both parents to age 6000 and adds the
// baby (age -24000) at a parent's exact position. Every other fresh baby villager (world-gen
// structures, dimension changes, cured baby zombie villagers, commands) is left alone.
// Runs on EntityJoinLevelEvent (server thread only). Never hook events that fire during
// world generation (e.g. FinalizeSpawnEvent, structure placement): KubeJS calls from
// worldgen threads deadlocked the server.
const $BreedVillager = Java.loadClass('net.minecraft.world.entity.npc.Villager')
const BRED_PARENT_AGE = 6000
const BRED_BABY_AGE = -24000

NativeEvents.onEvent('net.neoforged.neoforge.event.entity.EntityJoinLevelEvent', event => {
  if (event.getLevel().isClientSide()) return
  let baby = event.getEntity()
  if (!(baby instanceof $BreedVillager) || event.loadedFromDisk() || baby.getAge() != BRED_BABY_AGE) return
  let parents = event.getLevel().getEntitiesOfClass($BreedVillager, baby.getBoundingBox().inflate(0.5),
    v => v != baby && v.getAge() == BRED_PARENT_AGE && v.distanceToSqr(baby) < 0.0001)
  if (!parents.isEmpty()) event.setCanceled(true)
})
