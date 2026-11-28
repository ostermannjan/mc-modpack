// Engineers stay at their workbench (spec 7.4): players must travel to them.
// Mounting covers boats, minecarts, Create seats and contraptions (all go through
// Entity.startRiding); the tether covers everything that carries entities without mounting
// (trains, airships, water, pistons).
const $AnchorRegistries = Java.loadClass('net.minecraft.core.registries.BuiltInRegistries')
const $AnchorMemory = Java.loadClass('net.minecraft.world.entity.ai.memory.MemoryModuleType')
const $AnchorVillager = Java.loadClass('net.minecraft.world.entity.npc.Villager')
const TETHER_RANGE = 6
const TETHER_INTERVAL_TICKS = 40

function isEngineer(entity) {
  return entity instanceof $AnchorVillager &&
    String($AnchorRegistries.VILLAGER_PROFESSION.getKey(entity.getVillagerData().getProfession())) == 'kubejs:engineer'
}

NativeEvents.onEvent('net.neoforged.neoforge.event.entity.EntityMountEvent', event => {
  if (event.isMounting() && isEngineer(event.getEntityMounting())) event.setCanceled(true)
})

NativeEvents.onEvent('net.neoforged.neoforge.event.entity.EntityTravelToDimensionEvent', event => {
  if (isEngineer(event.getEntity())) event.setCanceled(true)
})

ServerEvents.tags('entity_type', event => {
  event.add('supplementaries:capture_blacklist', 'minecraft:villager')
})

// ponytail: scans all entities of every level every 2 s; fine for a 10-player server,
// switch to tracking engineers on spawn/load if profiling shows it.
ServerEvents.tick(event => {
  if (event.server.tickCount % TETHER_INTERVAL_TICKS != 0) return
  let levels = event.server.getAllLevels().iterator(), level, entities, i, e, site, pos
  while (levels.hasNext()) {
    level = levels.next()
    entities = level.getAllEntities().iterator()
    while (entities.hasNext()) {
      e = entities.next()
      if (!isEngineer(e)) continue
      site = e.getBrain().getMemory($AnchorMemory.JOB_SITE)
      // KubeJS exposes level.dimension as a ResourceLocation property.
      if (!site.isPresent() || String(site.get().dimension().location()) != String(level.dimension)) continue
      pos = site.get().pos()
      if (e.distanceToSqr(pos.getX() + 0.5, pos.getY(), pos.getZ() + 0.5) > TETHER_RANGE * TETHER_RANGE) {
        e.teleportTo(pos.getX() + 0.5, pos.getY() + 1, pos.getZ() + 0.5)
      }
    }
  }
})
