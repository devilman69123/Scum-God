extends Node2D

var entities: Dictionary = {}
var next_id: int = 0
var spawn_defs: Dictionary = {}
var building_defs: Dictionary = {}
var world_manager: Node2D
var ai_timer: float = 0.0
var sim_timer: float = 0.0
var sim_tick_count: int = 0
var paused: bool = false
var sim_speed: float = 1.0
var sim_speed_index: int = 1

func _ready() -> void:
	_load_spawn_tables()
	_load_buildings()
	EventBus.sim_paused.connect(_on_sim_paused)
	EventBus.sim_speed_changed.connect(_on_sim_speed_changed)

func setup(wm: Node2D) -> void:
	world_manager = wm

func _load_spawn_tables() -> void:
	var file := FileAccess.open("res://data/spawn_tables.json", FileAccess.READ)
	if file == null:
		return
	var json := JSON.new()
	json.parse(file.get_as_text())
	for entry in json.data.get("entities", []):
		spawn_defs[entry["type"]] = entry

func _load_buildings() -> void:
	var file := FileAccess.open("res://data/buildings.json", FileAccess.READ)
	if file == null:
		return
	var json := JSON.new()
	json.parse(file.get_as_text())
	for entry in json.data.get("buildings", []):
		building_defs[entry["id"]] = entry

func _process(delta: float) -> void:
	if paused or sim_speed <= 0.0:
		queue_redraw()
		return

	var scaled_delta := delta * sim_speed

	sim_timer += scaled_delta
	var sim_interval := 1.0 / GameConfig.SIM_TICK_RATE
	while sim_timer >= sim_interval:
		sim_timer -= sim_interval
		_sim_tick(sim_interval)

	ai_timer += scaled_delta
	var ai_interval := 1.0 / GameConfig.AI_TICK_RATE
	while ai_timer >= ai_interval:
		ai_timer -= ai_interval
		_ai_tick(ai_interval)

	queue_redraw()

func _sim_tick(dt: float) -> void:
	sim_tick_count += 1
	for id in entities:
		var entity: SimEntity = entities[id]
		if not entity.alive:
			continue
		if entity.is_building() and not entity.completed:
			entity.build_progress += dt
			if entity.build_progress >= entity.build_time:
				entity.completed = true
				entity.build_progress = entity.build_time
				EventBus.building_completed.emit(entity.building_type, int(entity.position.x), int(entity.position.y))
				ChronicleManager.log_building_completed(entity.building_type, entity.position)
		elif entity.is_mobile():
			_update_needs(entity, dt)
	EventBus.sim_tick.emit(sim_tick_count)

func _ai_tick(dt: float) -> void:
	for id in entities:
		var entity: SimEntity = entities[id]
		if not entity.alive or not entity.is_mobile():
			continue
		_ai_decide(entity, dt)

func _update_needs(entity: SimEntity, dt: float) -> void:
	entity.hunger = minf(entity.hunger + entity.hunger_rate * dt, 1.0)
	entity.thirst = minf(entity.thirst + entity.thirst_rate * dt, 1.0)

	# Warmth decay based on tile temperature
	var tile_temp := _get_tile_temperature(entity)
	var cold_factor := 1.0 - tile_temp
	entity.warmth = maxf(entity.warmth - entity.warmth_decay * cold_factor * dt, 0.0)

	# Shelter warmth bonus
	if entity.home_building_id >= 0 and entities.has(entity.home_building_id):
		var home: SimEntity = entities[entity.home_building_id]
		if home.completed and home.warmth_bonus > 0.0:
			entity.warmth = minf(entity.warmth + home.warmth_bonus * dt, 1.0)

	# Death checks
	if entity.hunger >= GameConfig.HUNGER_DEATH_THRESHOLD:
		_kill_entity(entity, "starvation")
	elif entity.thirst >= GameConfig.THIRST_DEATH_THRESHOLD:
		_kill_entity(entity, "dehydration")
	elif entity.warmth <= 0.0:
		_kill_entity(entity, "exposure")

func _get_tile_temperature(entity: SimEntity) -> float:
	if world_manager == null:
		return 0.5
	var tile: WorldTile = world_manager.get_world_data().get_tile(int(entity.position.x), int(entity.position.y))
	if tile == null:
		return 0.5
	return tile.temperature

func _ai_decide(entity: SimEntity, dt: float) -> void:
	# Priority: thirst > hunger > warmth > job > wander
	if entity.thirst > 0.5:
		var water := _find_nearest_water(entity)
		if water != Vector2.INF:
			_move_toward(entity, water, dt)
			if entity.position.distance_to(water) < 3.0:
				entity.thirst = maxf(entity.thirst - 0.5, 0.0)
			return

	if entity.hunger > 0.4:
		var food_id := _find_nearest_food(entity)
		if food_id >= 0:
			var food: SimEntity = entities[food_id]
			_move_toward(entity, food.position, dt)
			if entity.position.distance_to(food.position) < 4.0:
				entity.hunger = maxf(entity.hunger - 0.4, 0.0)
				_remove_entity(food_id)
			return

	if entity.warmth < 0.3:
		var shelter_id := _find_nearest_shelter(entity)
		if shelter_id >= 0:
			var shelter: SimEntity = entities[shelter_id]
			_move_toward(entity, shelter.position, dt)
			if entity.position.distance_to(shelter.position) < 6.0:
				entity.home_building_id = shelter_id
				entity.warmth = minf(entity.warmth + 0.3, 1.0)
			return

	# Job behavior
	if entity.job == "farmer" and entity.village_id >= 0:
		_do_farm_work(entity, dt)
		return

	# Wander
	if not entity.has_target or entity.position.distance_to(entity.target_position) < 2.0:
		entity.target_position = entity.position + Vector2(
			randf_range(-30, 30), randf_range(-30, 30)
		)
		entity.has_target = true
	_move_toward(entity, entity.target_position, dt)

func _move_toward(entity: SimEntity, target: Vector2, dt: float) -> void:
	var dir := (target - entity.position).normalized()
	var new_pos := entity.position + dir * entity.speed * dt
	# Basic walkability check
	var wx := int(new_pos.x)
	var wy := int(new_pos.y)
	if world_manager and world_manager.get_world_data().is_walkable(wx, wy):
		entity.position = new_pos

func _find_nearest_food(entity: SimEntity) -> int:
	var best_id := -1
	var best_dist := INF
	for id in entities:
		var other: SimEntity = entities[id]
		if not other.is_consumable():
			continue
		var dist := entity.position.distance_to(other.position)
		if dist < best_dist:
			best_dist = dist
			best_id = id
	return best_id

func _find_nearest_water(entity: SimEntity) -> Vector2:
	if world_manager == null:
		return Vector2.INF
	var best := Vector2.INF
	var best_dist := INF
	var search_radius := 40
	var ex := int(entity.position.x)
	var ey := int(entity.position.y)
	for dy in range(-search_radius, search_radius + 1):
		for dx in range(-search_radius, search_radius + 1):
			var wx := ex + dx
			var wy := ey + dy
			var tile: WorldTile = world_manager.get_world_data().get_tile(wx, wy)
			if tile == null:
				continue
			if tile.biome_id in ["shallow_water", "deep_ocean", "beach"]:
				var dist := entity.position.distance_to(Vector2(wx, wy))
				if dist < best_dist:
					best_dist = dist
					best = Vector2(wx, wy)
	return best

func _find_nearest_shelter(entity: SimEntity) -> int:
	var best_id := -1
	var best_dist := INF
	for id in entities:
		var other: SimEntity = entities[id]
		if not other.is_building() or other.building_type != "hut" or not other.completed:
			continue
		if other.occupants.size() >= other.shelter_capacity:
			continue
		var dist := entity.position.distance_to(other.position)
		if dist < best_dist:
			best_dist = dist
			best_id = id
	return best_id

func _do_farm_work(entity: SimEntity, dt: float) -> void:
	for id in entities:
		var building: SimEntity = entities[id]
		if not building.is_building() or building.building_type != "farm":
			continue
		if building.village_id != entity.village_id or not building.completed:
			continue
		_move_toward(entity, building.position, dt)
		if entity.position.distance_to(building.position) < 8.0:
			# Produce food at farm
			var food := spawn_entity("FOOD", building.position + Vector2(randf_range(-2, 2), randf_range(-2, 2)))
			if food:
				food.nutrition = building.food_output
		return

func spawn_entity(type_name: String, pos: Vector2) -> SimEntity:
	if entities.size() >= GameConfig.MAX_ENTITIES:
		return null
	if not spawn_defs.has(type_name):
		return null

	var def: Dictionary = spawn_defs[type_name]
	var entity := SimEntity.new(next_id)
	next_id += 1

	match type_name:
		"HUMAN":
			entity.entity_type = SimEntity.EntityType.HUMAN
			entity.display_name = NameGenerator.generate_name()
		"ANIMAL":
			entity.entity_type = SimEntity.EntityType.ANIMAL
		"FOOD":
			entity.entity_type = SimEntity.EntityType.FOOD
		"TREE":
			entity.entity_type = SimEntity.EntityType.TREE
		"ITEM":
			entity.entity_type = SimEntity.EntityType.ITEM

	var c: Array = def.get("color", [1, 1, 1])
	entity.color = Color(c[0], c[1], c[2])
	entity.size = def.get("size", 6)
	entity.position = pos
	entity.max_health = def.get("max_health", 100)
	entity.health = entity.max_health
	entity.hunger_rate = def.get("hunger_rate", 0.02)
	entity.thirst_rate = def.get("thirst_rate", 0.03)
	entity.warmth_decay = def.get("warmth_decay", 0.015)
	entity.speed = def.get("speed", 40.0)
	entity.nutrition = def.get("nutrition", 0.0)
	entity.hydration = def.get("hydration", 0.0)

	entities[entity.id] = entity
	EventBus.entity_spawned.emit(entity.id)

	if entity.is_human():
		ChronicleManager.log_birth(entity.display_name, pos)

	return entity

func spawn_building(building_id: String, pos: Vector2, village_id: int = -1) -> SimEntity:
	if not building_defs.has(building_id):
		return null
	var def: Dictionary = building_defs[building_id]
	var entity := SimEntity.new(next_id)
	next_id += 1
	entity.entity_type = SimEntity.EntityType.BUILDING
	entity.building_type = building_id
	entity.display_name = def.get("name", building_id)
	entity.position = pos
	var c: Array = def.get("color", [0.5, 0.5, 0.5])
	entity.color = Color(c[0], c[1], c[2])
	entity.size = def.get("size", 12)
	entity.build_time = def.get("build_time", 20.0)
	entity.warmth_bonus = def.get("warmth_bonus", 0.0)
	entity.shelter_capacity = def.get("shelter_capacity", 0)
	entity.food_output = def.get("food_output", 0.0)
	entity.storage_capacity = def.get("storage_capacity", 0)
	entity.village_id = village_id
	entity.completed = false
	entity.build_progress = 0.0
	entities[entity.id] = entity
	EventBus.building_placed.emit(building_id, int(pos.x), int(pos.y))
	EventBus.entity_spawned.emit(entity.id)
	return entity

func _kill_entity(entity: SimEntity, cause: String) -> void:
	entity.alive = false
	if entity.is_human():
		ChronicleManager.log_death(entity.display_name, cause)
	EventBus.entity_died.emit(entity.id)

func _remove_entity(id: int) -> void:
	if entities.has(id):
		entities.erase(id)

func get_entity_at(pos: Vector2, radius: float = 8.0) -> SimEntity:
	var best: SimEntity = null
	var best_dist := radius
	for id in entities:
		var entity: SimEntity = entities[id]
		if not entity.alive:
			continue
		var dist := entity.position.distance_to(pos)
		if dist < best_dist:
			best_dist = dist
			best = entity
	return best

func get_human_count() -> int:
	var count := 0
	for id in entities:
		if entities[id].is_human() and entities[id].alive:
			count += 1
	return count

func get_entities() -> Dictionary:
	return entities

func set_paused(p: bool) -> void:
	paused = p

func set_sim_speed_index(index: int) -> void:
	sim_speed_index = clampi(index, 0, GameConfig.SIM_SPEEDS.size() - 1)
	sim_speed = GameConfig.SIM_SPEEDS[sim_speed_index]
	EventBus.sim_speed_changed.emit(sim_speed)

func _on_sim_paused(p: bool) -> void:
	paused = p

func _on_sim_speed_changed(speed: float) -> void:
	sim_speed = speed

func _draw() -> void:
	for id in entities:
		var entity: SimEntity = entities[id]
		if not entity.alive and not entity.is_building():
			continue
		var draw_pos := entity.position * GameConfig.TILE_SIZE
		if entity.is_building():
			var alpha := 0.5 if not entity.completed else 1.0
			draw_rect(
				Rect2(draw_pos - Vector2(entity.size / 2, entity.size / 2), Vector2(entity.size, entity.size)),
				Color(entity.color, alpha)
			)
			if not entity.completed:
				var progress := entity.build_progress / entity.build_time
				draw_rect(
					Rect2(draw_pos.x - entity.size / 2, draw_pos.y + entity.size / 2, entity.size * progress, 2),
					Color.YELLOW
				)
		else:
			draw_circle(draw_pos, entity.size / 2, entity.color)
			# Need indicators
			if entity.is_human():
				var bar_y := draw_pos.y - entity.size / 2 - 4
				draw_rect(Rect2(draw_pos.x - 4, bar_y, 8 * (1.0 - entity.hunger), 2), Color.GREEN)
				draw_rect(Rect2(draw_pos.x - 4, bar_y - 3, 8 * (1.0 - entity.thirst), 2), Color.CYAN)
				draw_rect(Rect2(draw_pos.x - 4, bar_y - 6, 8 * entity.warmth, 2), Color.ORANGE)

func serialize() -> Dictionary:
	var entity_list: Array = []
	for id in entities:
		entity_list.append(entities[id].to_dict())
	return {
		"next_id": next_id,
		"entities": entity_list,
		"sim_tick_count": sim_tick_count,
	}

func deserialize(data: Dictionary) -> void:
	entities.clear()
	next_id = data.get("next_id", 0)
	sim_tick_count = data.get("sim_tick_count", 0)
	for entry in data.get("entities", []):
		var entity := SimEntity.new()
		entity.from_dict(entry)
		entities[entity.id] = entity
