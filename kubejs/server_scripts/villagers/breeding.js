// No villager breeding (spec 7.4): bred villagers would let players build trading halls at
// home and break the regional markets. Cured zombie villagers spawn as CONVERSION and are
// unaffected. NeoForge 1.21.1 does not fire BabyEntitySpawnEvent for villagers, so the
// baby's spawn is cancelled instead (NeoForge then aborts the birth).
const $Villager = Java.loadClass('net.minecraft.world.entity.npc.Villager')

NativeEvents.onEvent('net.neoforged.neoforge.event.entity.living.FinalizeSpawnEvent', event => {
  if (event.getEntity() instanceof $Villager && String(event.getSpawnType().name()) == 'BREEDING') {
    event.setSpawnCancelled(true)
  }
})
