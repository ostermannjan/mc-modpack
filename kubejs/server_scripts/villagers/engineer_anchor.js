// Engineers stay at their workbench (spec 7.4): players must travel to them.
// A server-thread tether dismounts engineers (boats, minecarts, Create seats/contraptions)
// and returns them to their job site; it also covers carrying without mounting (trains,
// airships, water, pistons). No EntityMountEvent hook: it can fire during world generation,
// and KubeJS calls from worldgen threads deadlocked the server.
const $AnchorRegistries = Java.loadClass('net.minecraft.core.registries.BuiltInRegistries')
const $AnchorMemory = Java.loadClass('net.minecraft.world.entity.ai.memory.MemoryModuleType')
const $AnchorVillager = Java.loadClass('net.minecraft.world.entity.npc.Villager')
const TETHER_RANGE = 6
const TETHER_INTERVAL_TICKS = 40

function isEngineer(entity) {
  return entity instanceof $AnchorVillager &&
    String($AnchorRegistries.VILLAGER_PROFESSION.getKey(entity.getVillagerData().getProfession())) == 'kubejs:engineer'
}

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
      // Dismounted engineers are also put back on the bench, out of the vehicle's reach.
      if (e.isPassenger() || e.distanceToSqr(pos.getX() + 0.5, pos.getY(), pos.getZ() + 0.5) > TETHER_RANGE * TETHER_RANGE) {
        e.stopRiding()
        e.teleportTo(pos.getX() + 0.5, pos.getY() + 1, pos.getZ() + 0.5)
      }
    }
  }
})
