class_name ChunkRenderer
extends Node2D

var chunk: ChunkData
var biome_registry: BiomeRegistry
var texture: ImageTexture
var sprite: Sprite2D
var _image: Image
var _globe_shader: Shader = preload("res://shaders/globe_curvature.gdshader")
var _pending_upload: bool = false

func setup(c: ChunkData, registry: BiomeRegistry) -> void:
	chunk = c
	biome_registry = registry
	name = "Chunk_%d_%d" % [c.chunk_x, c.chunk_y]
	position = Vector2(
		c.chunk_x * GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE,
		c.chunk_y * GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE
	)

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	texture = ImageTexture.new()
	_image = Image.create(
		GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE,
		GameConfig.CHUNK_SIZE * GameConfig.TILE_SIZE,
		false,
		Image.FORMAT_RGBA8
	)
	_update_texture()

func _process(_delta: float) -> void:
	if _pending_upload:
		_flush_texture()

func _ensure_shader_material() -> void:
	if not GameConfig.use_globe_shader:
		sprite.material = null
		return
	if sprite.material != null:
		return
	var material := ShaderMaterial.new()
	material.shader = _globe_shader
	material.set_shader_parameter("planet_height", GameConfig.WORLD_HEIGHT * GameConfig.TILE_SIZE)
	material.set_shader_parameter("world_pixel_y", position.y)
	material.set_shader_parameter("curvature", 0.22)
	sprite.material = material

func _update_texture() -> void:
	for ly in GameConfig.CHUNK_SIZE:
		for lx in GameConfig.CHUNK_SIZE:
			_paint_tile(lx, ly)
	_flush_texture()
	_ensure_shader_material()
	if sprite.material is ShaderMaterial:
		(sprite.material as ShaderMaterial).set_shader_parameter("world_pixel_y", position.y)

func _flush_texture() -> void:
	texture.set_image(_image)
	sprite.texture = texture
	_pending_upload = false
	chunk.dirty = false

func _paint_tile(local_x: int, local_y: int) -> void:
	var tile: WorldTile = chunk.tiles[local_y][local_x]
	var px := local_x * GameConfig.TILE_SIZE
	var py := local_y * GameConfig.TILE_SIZE
	var world_x := chunk.chunk_x * GameConfig.CHUNK_SIZE + local_x
	var world_y := chunk.chunk_y * GameConfig.CHUNK_SIZE + local_y
	TileArt.paint_tile(_image, px, py, tile, biome_registry, world_x, world_y)

func refresh() -> void:
	if chunk.dirty:
		_update_texture()

func refresh_tile(local_x: int, local_y: int) -> void:
	if _image == null:
		return
	_paint_tile(local_x, local_y)
	_pending_upload = true
