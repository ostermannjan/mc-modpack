// Every large CTOV village (spec 7.4: engineer "only in large villages") gets one engineer
// workbench on its town square plus an engineer, the first time a player stands in it.
// - Not via CTOV's template pools: they are shared by all village sizes and CC BY-NC-ND.
// - Not at world generation: KubeJS calls from worldgen threads deadlocked the server, so
//   this runs on the server thread from a player tick.
const $PlaceHeightmap = Java.loadClass('net.minecraft.world.level.levelgen.Heightmap$Types')
const $PlaceBlockPos = Java.loadClass('net.minecraft.core.BlockPos')
const $PlaceEntityType = Java.loadClass('net.minecraft.world.entity.EntityType')
const $PlaceVillagerType = Java.loadClass('net.minecraft.world.entity.npc.VillagerType')
const $PlaceRegistries = Java.loadClass('net.minecraft.core.registries.BuiltInRegistries')
const $PlaceRL = Java.loadClass('net.minecraft.resources.ResourceLocation')
const $PlaceOccupancy = Java.loadClass('net.minecraft.world.entity.ai.village.poi.PoiManager$Occupancy')
const $PlaceVillager = Java.loadClass('net.minecraft.world.entity.npc.Villager')
const $PlaceAABB = Java.loadClass('net.minecraft.world.phys.AABB')
const SQUARE_SEARCH_RADIUS = 12
const SQUARE_MAX_RISE = 3 // blocks above the town center's base: skips roofs and well tops
const BENCH_LOOKUP_RADIUS = 96
const FURNISH_INTERVAL_TICKS = 100

const $PlaceTagKey = Java.loadClass('net.minecraft.tags.TagKey')
const $PlaceRegistryKeys = Java.loadClass('net.minecraft.core.registries.Registries')
// getStructureWithPieceAt is overloaded and Rhino cannot choose between the overloads, so
// the TagKey overload is selected explicitly by signature (see pieceAt).
const LARGE_VILLAGES = $PlaceTagKey.create($PlaceRegistryKeys.STRUCTURE, $PlaceRL.parse('modpack:large_villages'))

function pieceAt(level, pos) {
  return level.structureManager()['getStructureWithPieceAt(net.minecraft.core.BlockPos,net.minecraft.tags.TagKey)'](pos, LARGE_VILLAGES)
}

// Free ground spot closest to the square's center.
function findSquareSpot(level, cx, cz, baseY) {
  let best = null, bestDist = Number.MAX_VALUE, dx, dz, x, z, y, pos, d
  for (dx = -SQUARE_SEARCH_RADIUS; dx <= SQUARE_SEARCH_RADIUS; dx++) {
    for (dz = -SQUARE_SEARCH_RADIUS; dz <= SQUARE_SEARCH_RADIUS; dz++) {
      x = cx + dx; z = cz + dz
      y = level.getHeight($PlaceHeightmap.MOTION_BLOCKING_NO_LEAVES, x, z)
      if (y < baseY || y > baseY + SQUARE_MAX_RISE) continue
      pos = new $PlaceBlockPos(x, y, z)
      if (!level.getBlockState(pos).isAir() || !level.getBlockState(pos.above()).isAir()) continue
      if (level.getBlockState(pos.below()).isAir() || !level.getFluidState(pos.below()).isEmpty()) continue
      d = dx * dx + dz * dz
      if (d < bestDist) { best = pos; bestDist = d }
    }
  }
  return best
}

function spawnEngineer(level, bench) {
  let villager = $PlaceEntityType.VILLAGER.create(level)
  villager.setPos(bench.getX() + 0.5, bench.getY() + 1, bench.getZ() + 0.5)
  villager.setVillagerData(villager.getVillagerData()
    .setType($PlaceVillagerType.byBiome(level.getBiome(bench)))
    .setProfession($PlaceRegistries.VILLAGER_PROFESSION.get($PlaceRL.parse('kubejs:engineer')))
    .setLevel(1))
  villager.setVillagerXp(1) // keeps the profession until it claims the workbench
  villager.setPersistenceRequired()
  level.addFreshEntity(villager)
}

// Outcome per village, persisted with the world: furnished villages and villages without a
// free spot are not scanned again on every player tick.
function villageKey(start) {
  let c = start.getChunkPos()
  return `${c.x},${c.z}`
}

// Returns 'furnished', 'already', 'unloaded' or 'no-spot'.
function furnishVillage(level, start) {
  let done = level.server.persistentData.getCompound('modpack_furnished')
  let key = villageKey(start)
  if (done.contains(key)) return done.getString(key)
  let result = placeEngineer(level, start)
  if (result != 'unloaded') {
    done.putString(key, result == 'furnished' ? 'already' : result)
    level.server.persistentData.put('modpack_furnished', done)
  }
  return result
}

function placeEngineer(level, start) {
  let square = start.getPieces().get(0).getBoundingBox() // the start piece is the town center
  let center = square.getCenter()
  if (!level.isLoaded(center)) return 'unloaded'
  let hasBench = level.getPoiManager().getInRange(
    holder => String(holder.unwrapKey().get().location()) == 'kubejs:engineer_workbench',
    center, BENCH_LOOKUP_RADIUS, $PlaceOccupancy.ANY).findAny().isPresent()
  if (hasBench) return 'already'
  let spot = findSquareSpot(level, center.getX(), center.getZ(), square.minY())
  if (spot == null) {
    console.warn(`No free spot for the engineer workbench near ${center}`)
    return 'no-spot'
  }
  level.setBlock(spot, $PlaceRegistries.BLOCK.get($PlaceRL.parse('kubejs:engineer_workbench')).defaultBlockState(), 3)
  spawnEngineer(level, spot)
  return 'furnished'
}

// Nearest naturally generated large village (smoke tests / ops). Loads its chunks.
function nearestLargeVillage(level, origin) {
  let tag = level.registryAccess().registryOrThrow($PlaceRegistryKeys.STRUCTURE).getTag(LARGE_VILLAGES)
  if (!tag.isPresent()) return null
  let found = level.getChunkSource().getGenerator().findNearestMapStructure(level, tag.get(), origin, 200, false)
  if (found == null) return null
  // The found position lies in the structure's start chunk, which stores the start.
  let pos = found.getFirst()
  let start = level.getChunk(pos.getX() >> 4, pos.getZ() >> 4).getStartForStructure(found.getSecond().value())
  return start != null && start.isValid() ? start : null
}

function countAround(level, center) {
  let poi = level.getPoiManager().getInRange(
    holder => String(holder.unwrapKey().get().location()) == 'kubejs:engineer_workbench',
    center, BENCH_LOOKUP_RADIUS, $PlaceOccupancy.ANY).count()
  let engineers = level.getEntitiesOfClass($PlaceVillager, new $PlaceAABB(center).inflate(BENCH_LOOKUP_RADIUS),
    v => String($PlaceRegistries.VILLAGER_PROFESSION.getKey(v.getVillagerData().getProfession())) == 'kubejs:engineer').size()
  return `poi=${poi} engineers=${engineers}`
}

PlayerEvents.tick(event => {
  let player = event.player
  if (player.tickCount % FURNISH_INTERVAL_TICKS != 0) return
  let level = player.level
  let start = pieceAt(level, player.blockPosition())
  if (start.isValid()) furnishVillage(level, start)
})

ServerEvents.commandRegistry(event => {
  const { commands: Commands } = event
  // modpack-furnish-nearest: furnishes the nearest large village and reports what is there
  event.register(Commands.literal('modpack-furnish-nearest')
    .requires(src => src.hasPermission(4))
    .executes(ctx => {
      let result
      try {
        let level = ctx.source.level
        let start = nearestLargeVillage(level, $PlaceBlockPos.containing(ctx.source.position))
        if (start == null) {
          result = 'none'
        } else {
          let center = start.getPieces().get(0).getBoundingBox().getCenter()
          // A player standing there would keep the square loaded; the command forces it instead
          // (3x3 chunks: the bench can land in a neighbor chunk of the center).
          let ccx = center.getX() >> 4, ccz = center.getZ() >> 4, fx, fz
          for (fx = -1; fx <= 1; fx++) for (fz = -1; fz <= 1; fz++) level.setChunkForced(ccx + fx, ccz + fz, true)
          let state = furnishVillage(level, start)
          result = `${state} ${countAround(level, center)}`
        }
      } catch (e) {
        result = `error ${e}`
      }
      ctx.source.sendSystemMessage(Text.of(`furnish: ${result}`))
      return 1
    }))
})
