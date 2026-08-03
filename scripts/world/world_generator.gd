class_name WorldGenerator
extends RefCounted

var noise: FastNoiseLite
var moisture_noise: FastNoiseLite
var temperature_noise: FastNoiseLite

func _init() -> void:
	noise = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.008
	noise.fractal_octaves = 5

	moisture_noise = FastNoiseLite.new()
	moisture_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	moisture_noise.frequency = 0.012
	moisture_noise.seed = 42

	temperature_noise = FastNoiseLite.new()
	temperature_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	temperature_noise.frequency = 0.006
	temperature_noise.seed = 99

func generate(world_data: WorldData, seed_value: int = 0) -> void:
	noise.seed = seed_value
	moisture_noise.seed = seed_value + 42
	temperature_noise.seed = seed_value + 99

	var center_x := GameConfig.WORLD_WIDTH / 2.0
	var center_y := GameConfig.WORLD_HEIGHT / 2.0
	var max_dist := minf(center_x, center_y)

	for wy in GameConfig.WORLD_HEIGHT:
		for wx in GameConfig.WORLD_WIDTH:
			var tile := world_data.get_tile(wx, wy)

			var nx := float(wx) / GameConfig.WORLD_WIDTH
			var ny := float(wy) / GameConfig.WORLD_HEIGHT
			var dist := Vector2(wx - center_x, wy - center_y).length() / max_dist
			var island_mask := 1.0 - smoothstep(0.5, 1.0, dist)

			var n := noise.get_noise_2d(wx, wy)
			tile.elevation = clampf((n * 0.5 + 0.5) * island_mask, 0.0, 1.0)

			var m := moisture_noise.get_noise_2d(wx, wy)
			tile.moisture = clampf(m * 0.5 + 0.5, 0.0, 1.0)

			var lat_factor := 1.0 - absf(ny - GameConfig.LATITUDE) * 2.0
			var t := temperature_noise.get_noise_2d(wx, wy)
			tile.temperature = clampf(lat_factor * 0.6 + (t * 0.5 + 0.5) * 0.4 - tile.elevation * 0.3, 0.0, 1.0)

			tile.fertility = tile.moisture * 0.6 + (1.0 - absf(tile.elevation - 0.55)) * 0.4
			tile.water_table = tile.moisture * 0.5 if tile.elevation < GameConfig.SEA_LEVEL + 0.1 else 0.0

			world_data.update_biome(wx, wy)

	world_data.mark_all_dirty()

func smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
