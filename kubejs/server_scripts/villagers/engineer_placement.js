// Every large CTOV village (spec 7.4: engineer "only in large villages") gets one engineer
// workbench on its town square plus an engineer. Done at placement time instead of editing
// CTOV's template pools: their data is CC BY-NC-ND and the pools are shared by all sizes.
const $PlaceHeightmap = Java.loadClass('net.minecraft.world.level.levelgen.Heightmap$Types')
const $PlaceBlockPos = Java.loadClass('net.minecraft.core.BlockPos')
const $PlaceEntityType = Java.loadClass('net.minecraft.world.entity.EntityType')
const $PlaceVillagerType = Java.loadClass('net.minecraft.world.entity.npc.VillagerType')
const $PlaceRegistries = Java.loadClass('net.minecraft.core.registries.BuiltInRegistries')
const $PlaceRL = Java.loadClass('net.minecraft.resources.ResourceLocation')
const SQUARE_SEARCH_RADIUS = 12
const SQUARE_MAX_RISE = 3 // blocks above the town center's base: skips roofs and well tops

// Free ground spot closest to the square's center, inside the chunk being generated.
function findSquareSpot(level, cx, cz, baseY, chunk) {
  let best = null, bestDist = Number.MAX_VALUE, dx, dz, x, z, y, pos, d
  for (dx = -SQUARE_SEARCH_RADIUS; dx <= SQUARE_SEARCH_RADIUS; dx++) {
    for (dz = -SQUARE_SEARCH_RADIUS; dz <= SQUARE_SEARCH_RADIUS; dz++) {
      x = cx + dx; z = cz + dz
      if ((x >> 4) != chunk.x || (z >> 4) != chunk.z) continue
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
  let villager = $PlaceEntityType.VILLAGER.create(level.getLevel())
  villager.setPos(bench.getX() + 0.5, bench.getY() + 1, bench.getZ() + 0.5)
  let profession = $PlaceRegistries.VILLAGER_PROFESSION.get($PlaceRL.parse('kubejs:engineer'))
  villager.setVillagerData(villager.getVillagerData()
    .setType($PlaceVillagerType.byBiome(level.getBiome(bench)))
    .setProfession(profession)
    .setLevel(1))
  villager.setVillagerXp(1) // keeps the profession until it claims the workbench
  villager.setPersistenceRequired()
  level.addFreshEntityWithPassengers(villager)
}

MoreJS.structureAfterPlace(event => {
  if (String(event.id).indexOf('ctov:large/') != 0) return
  let pieces = event.piecesContainer.pieces()
  if (pieces.isEmpty()) return
  let square = pieces.get(0).getBoundingBox() // the start piece is the town center
  let cx = square.getCenter().getX(), cz = square.getCenter().getZ()
  let chunk = event.chunkPos
  // Placement runs per chunk; act once, in the chunk that holds the square's center.
  if ((cx >> 4) != chunk.x || (cz >> 4) != chunk.z) return
  let level = event.worldGenLevel
  let spot = findSquareSpot(level, cx, cz, square.minY(), chunk)
  if (spot == null) {
    console.warn(`No free spot for the engineer workbench in ${event.id} at ${cx}, ${cz}`)
    return
  }
  level.setBlock(spot, $PlaceRegistries.BLOCK.get($PlaceRL.parse('kubejs:engineer_workbench')).defaultBlockState(), 3)
  spawnEngineer(level, spot)
})
