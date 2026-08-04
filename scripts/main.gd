extends Node2D

@onready var world_manager: Node2D = $WorldManager
@onready var spawn_manager: Node2D = $SpawnManager
@onready var god_tool_manager: Node2D = $GodToolManager
@onready var village_manager: Node = $VillageManager
@onready var game_camera: Camera2D = $GameCamera
@onready var hud: CanvasLayer = $HUD

var _seeded: bool = false
var _allow_focus_pause: bool = false
## When >= 0, used instead of randi() for deterministic startup (tests/tools).
var startup_seed: int = -1

func _ready() -> void:
	# Connect and set up managers BEFORE generate_world emits world_generated
	EventBus.world_generated.connect(_on_world_generated)
	spawn_manager.setup(world_manager, village_manager, game_camera)
	god_tool_manager.setup(world_manager, spawn_manager, village_manager, game_camera)
	hud.setup(god_tool_manager, spawn_manager, world_manager, game_camera, village_manager)
	SaveManager.set_main(self)
	_launch_from_session()
	# Avoid pausing on spurious focus-out during window init (desktop/editor)
	get_tree().create_timer(1.0).timeout.connect(func() -> void: _allow_focus_pause = true)

func _launch_from_session() -> void:
	var session := get_node_or_null("/root/GameSession")
	if session and session.launch_mode == GameSession.LaunchMode.LOAD_GAME:
		if SaveManager.load_game(session.save_slot):
			_seeded = true
			return
		push_warning("Failed to load save %s — starting a new world." % session.save_slot)
		session.skip_starter_content = false
		_generate_world(_resolve_world_seed(session))
		return

	if session and session.launch_mode == GameSession.LaunchMode.NEW_GAME:
		_start_new_game(session)
		return

	_generate_world(startup_seed if startup_seed >= 0 else randi())

func _start_new_game(session: Node) -> void:
	if session.map_id != "":
		var map_data := MapLibrary.get_map_data(session.map_id)
		if not map_data.is_empty():
			world_manager.load_map_snapshot(map_data.get("world", {}))
			return
	_generate_world(_resolve_world_seed(session))

func _resolve_world_seed(session: Node) -> int:
	if session and session.world_seed >= 0:
		return session.world_seed
	if startup_seed >= 0:
		return startup_seed
	return randi()

func _generate_world(world_seed: int) -> void:
	world_manager.generate_world(world_seed)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_pause_sim(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and _allow_focus_pause:
		_pause_sim(true)

func _pause_sim(paused: bool) -> void:
	if spawn_manager:
		spawn_manager.set_paused(paused)
	EventBus.sim_paused.emit(paused)

func _on_world_generated() -> void:
	if _seeded:
		return
	var session := get_node_or_null("/root/GameSession")
	if session and session.skip_starter_content:
		_seeded = true
		ChronicleManager.log_custom("An empty land awaits. Only Scum God may bring forth life.")
		ChronicleManager.log_custom("Spawn humans to found villages. Place food and shelter nearby while they settle.")
		return
	_seeded = true
	_seed_starter_content()

func _seed_starter_content() -> void:
	var cx := GameConfig.WORLD_WIDTH / 2
	var cy := GameConfig.WORLD_HEIGHT / 2
	var center := Vector2(cx, cy)

	var spawn_pos := _find_walkable_near(center, 40)
	if spawn_pos == Vector2.INF:
		spawn_pos = center

	_spawn_humans(5, spawn_pos)

	for i in 3:
		spawn_manager.spawn_entity("DEER", spawn_pos + Vector2(randf_range(-18, 18), randf_range(-18, 18)))
	spawn_manager.spawn_entity("SHEEP", spawn_pos + Vector2(randf_range(-10, 10), randf_range(-10, 10)))

	for i in 4:
		var seed_pos := spawn_pos + Vector2(randf_range(-14, 14), randf_range(-14, 14))
		if spawn_manager.is_position_walkable(int(seed_pos.x), int(seed_pos.y)):
			spawn_manager.spawn_entity("WHEAT_SEED", seed_pos)

	for i in 8:
		spawn_manager.spawn_entity("FOOD", spawn_pos + Vector2(randf_range(-12, 12), randf_range(-12, 12)))

	var village: VillageManager.Village = village_manager.create_village(spawn_pos)

	var hut_pos := _find_building_site_near(spawn_pos + Vector2(5, 3), 32, "hut")
	if hut_pos != Vector2.INF:
		var hut: SimEntity = spawn_manager.spawn_building("hut", hut_pos, village.id)
		if hut:
			village_manager.add_building(village.id, hut.id)

	var farm_pos := _find_building_site_near(spawn_pos + Vector2(-8, 8), 32, "farm")
	if farm_pos != Vector2.INF:
		var farm: SimEntity = spawn_manager.spawn_building("farm", farm_pos, village.id)
		if farm:
			village_manager.add_building(village.id, farm.id)

	for i in 6:
		var pos := spawn_pos + Vector2(randf_range(-20, 20), randf_range(-20, 20))
		if spawn_manager.is_position_walkable(int(pos.x), int(pos.y)):
			spawn_manager.spawn_entity("TREE", pos)

	var entities: Dictionary = spawn_manager.get_entities()
	for id in entities:
		var entity: SimEntity = entities[id]
		if entity.is_human():
			village_manager.add_member(village.id, id)

	village_manager.assign_founding_jobs(village.id)

	ChronicleManager.log_custom("The world awakens. Five souls wander a new land.")
	_seed_rival_wanderers()

func _seed_rival_wanderers() -> void:
	var cx := GameConfig.WORLD_WIDTH / 2
	var cy := GameConfig.WORLD_HEIGHT / 2
	var offsets: Array = [Vector2(72, -48), Vector2(-68, 52)]
	for offset in offsets:
		var origin: Vector2 = Vector2(cx, cy) + offset
		var cluster_center := _find_walkable_near(origin, 50)
		if cluster_center == Vector2.INF:
			continue
		for i in 3:
			var pos := cluster_center + Vector2(randf_range(-4, 4), randf_range(-4, 4))
			if spawn_manager.is_position_walkable(int(pos.x), int(pos.y)):
				spawn_manager.spawn_entity("HUMAN", pos)

func _spawn_humans(count: int, origin: Vector2) -> void:
	var spawned := 0
	var attempts := 0
	var max_attempts := count * 30
	while spawned < count and attempts < max_attempts:
		attempts += 1
		var pos := origin + Vector2(randf_range(-12, 12), randf_range(-12, 12))
		if spawn_manager.is_position_walkable(int(pos.x), int(pos.y)):
			spawn_manager.spawn_entity("HUMAN", pos)
			spawned += 1
	# Guaranteed fallback so the world is never empty
	if spawned == 0:
		var fallback := _find_walkable_near(origin, 60)
		if fallback != Vector2.INF:
			for i in count:
				spawn_manager.spawn_entity("HUMAN", fallback + Vector2(i % 3, int(i / 3)))

func _find_building_site_near(origin: Vector2, radius: int, building_id: String) -> Vector2:
	var building_size: float = 12.0
	if spawn_manager.building_defs.has(building_id):
		building_size = float(spawn_manager.building_defs[building_id].get("size", 12))
	if spawn_manager.can_place_building(origin, building_size):
		return origin
	for r in range(1, radius + 1):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var pos := origin + Vector2(dx, dy)
				if spawn_manager.can_place_building(pos, building_size):
					return pos
	return Vector2.INF

func _find_walkable_near(origin: Vector2, radius: int) -> Vector2:
	if spawn_manager.is_position_walkable(int(origin.x), int(origin.y)):
		return origin
	for r in range(1, radius + 1):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var pos := origin + Vector2(dx, dy)
				if spawn_manager.is_position_walkable(int(pos.x), int(pos.y)):
					return pos
	return Vector2.INF
