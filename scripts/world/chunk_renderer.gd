class_name ChunkRenderer
extends Node2D

var chunk: ChunkData
var biome_registry: BiomeRegistry
var texture: ImageTexture
var sprite: Sprite2D

func _init(c: ChunkData, registry: BiomeRegistry) -> void:
	chunk = c
	biome_registry = registry
	name = "Chunk_%d_%d" % [c.chunk_x, c.chunk_y]
	position = Vector2(
		c.chunk_x * GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE,
		c.chunk_y * GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE
	)
	_build_sprite()

func _build_sprite() -> void:
	sprite = Sprite2D.new()
	sprite.centered = false
	add_child(sprite)
	texture = ImageTexture.new()
	_update_texture()

func _update_texture() -> void:
	var img := Image.create(
		GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE,
		GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE,
		false,
		Image.FORMAT_RGBA8
	)
	for ly in GameConfig.CHUNK_SIZE:
		for lx in GameConfig.CHUNK_SIZE:
			var tile: WorldTile = chunk.tiles[ly][lx]
			var color := biome_registry.get_color(tile.biome_id)
			# Subtle elevation shading
			var shade := 0.85 + tile.elevation * 0.15
			color = Color(color.r * shade, color.g * shade, color.b * shade)
			for py in GameConfig.TILE_SIZE:
				for px in GameConfig.TILE_SIZE:
					img.set_pixel(
						lx * GameConfig.TILE_SIZE + px,
						ly * GameConfig.TILE_SIZE + py,
						color
					)
	texture.set_image(img)
	sprite.texture = texture
	chunk.dirty = false

func refresh() -> void:
	if chunk.dirty:
		_update_texture()
