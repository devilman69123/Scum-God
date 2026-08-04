extends Node2D

const SpatialGridScript = preload("res://scripts/world/spatial_grid.gd")
const PathSystemScript = preload("res://scripts/world/path_system.gd")

var entities: Dictionary = {}
var next_id: int = 0
var spawn_defs: Dictionary = {}
var building_defs: Dictionary = {}
var world_manager: Node2D
var village_manager: Node
var game_camera: Camera2D
var ai_timer: float = 0.0
var sim_timer: float = 0.0
var sim_tick_count: int = 0
var paused: bool = false
var sim_speed: float = 1.0
var sim_speed_index: int = 1
var farm_cooldowns: Dictionary = {}
var fish_cooldowns: Dictionary = {}
var cleanup_timer: float = 0.0
var _founding_tick_accum: int = 0
var _village_ai_accum: int = 0
var _job_balance_accum: int = 0
var _life_repro_accum: int = 0
var _active_raids: Dictionary = {}
var _enslave_attempt_cooldowns: Dictionary = {}
var _spatial_grid = SpatialGridScript.new()
var _human_count: int = 0
var _needs_redraw: bool = true

func _ready() -> void:
	_load_spawn_tables()
	_load_buildings()
	EventBus.sim_paused.connect(_on_sim_paused)
	EventBus.sim_speed_changed.connect(_on_sim_speed_changed)

func setup(wm: Node2D, vm: Node = null, camera: Camera2D = null) -> void:
	world_manager = wm
	village_manager = vm
	game_camera = camera
	if village_manager and village_manager.has_method("set_spawn_manager"):
		village_manager.set_spawn_manager(self)

func _social() -> Node:
	return get_node_or_null("/root/SocialManager")

func _society() -> Node:
	return get_node_or_null("/root/SocietyManager")

func _jobs() -> Node:
	return get_node_or_null("/root/JobManager")

func reload_data_tables() -> void:
	spawn_defs.clear()
	building_defs.clear()
	_load_spawn_tables()
	_load_buildings()

func _data_path(filename: String) -> String:
	var mod_loader := get_node_or_null("/root/ModLoader")
	if mod_loader:
		return mod_loader.get_data_path(filename)
	return "res://data/" + filename

func _load_spawn_tables() -> void:
	spawn_defs.clear()
	var file := FileAccess.open(_data_path("spawn_tables.json"), FileAccess.READ)
	if file == null:
		push_error("Failed to open spawn_tables.json")
		return
	var json := JSON.new()
	var err := json.parse(file.get_as_text())
	if err != OK:
		push_error("Failed to parse spawn_tables.json")
		return
	for entry in json.data.get("entities", []):
		spawn_defs[entry["type"]] = entry

func _load_buildings() -> void:
	building_defs.clear()
	var file := FileAccess.open(_data_path("buildings.json"), FileAccess.READ)
	if file == null:
		push_error("Failed to open buildings.json")
		return
	var json := JSON.new()
	var err := json.parse(file.get_as_text())
	if err != OK:
		push_error("Failed to parse buildings.json")
		return
	for entry in json.data.get("buildings", []):
		building_defs[entry["id"]] = entry

func _process(delta: float) -> void:
	if paused or sim_speed <= 0.0:
		if _needs_redraw:
			queue_redraw()
			_needs_redraw = false
		return

	var scaled_delta := delta * sim_speed

	sim_timer += scaled_delta
	var sim_interval := 1.0 / GameConfig.sim_tick_rate
	var sim_ticks := 0
	while sim_timer >= sim_interval and sim_ticks < GameConfig.max_sim_ticks_per_frame:
		sim_timer -= sim_interval
		_sim_tick(sim_interval)
		sim_ticks += 1
		_needs_redraw = true

	ai_timer += scaled_delta
	var ai_interval := 1.0 / GameConfig.ai_tick_rate
	var ai_ticks := 0
	while ai_timer >= ai_interval and ai_ticks < GameConfig.max_ai_ticks_per_frame:
		ai_timer -= ai_interval
		_ai_tick(ai_interval)
		ai_ticks += 1
		_needs_redraw = true

	cleanup_timer += scaled_delta
	if cleanup_timer >= GameConfig.DEAD_CLEANUP_INTERVAL:
		cleanup_timer = 0.0
		_cleanup_dead_entities()

	if _needs_redraw:
		queue_redraw()
		_needs_redraw = false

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
				if village_manager and entity.village_id >= 0:
					var village: VillageManager.Village = village_manager.get_village(entity.village_id)
					var era := get_node_or_null("/root/EraManager")
					if village and era and era.has_method("award_building_xp"):
						era.award_building_xp(village)
				var chronicle := get_node_or_null("/root/ChronicleManager")
				if chronicle:
					chronicle.log_building_completed(entity.building_type, entity.position)
				var audio := get_node_or_null("/root/AudioManager")
				if audio and audio.has_method("play_event"):
					audio.play_event("building")
		elif entity.is_mobile():
			_update_needs(entity, dt)
		elif entity.is_crop() and entity.growth_progress < 1.0:
			_update_crop_growth(entity, dt)
			_needs_redraw = true
	_founding_tick_accum += 1
	var social := _social()
	var founding_interval: int = int(social.config.get("founding_check_interval_ticks", 80)) if social else 80
	if founding_interval > 0 and _founding_tick_accum >= founding_interval:
		_founding_tick_accum = 0
		if village_manager:
			village_manager.check_emergent_founding()
	_village_ai_accum += 1
	var village_ai_interval: int = int(social.config.get("village_ai_interval_ticks", 40)) if social else 40
	if village_ai_interval > 0 and _village_ai_accum >= village_ai_interval:
		_village_ai_accum = 0
		_village_ai_tick()
	_job_balance_accum += 1
	if village_ai_interval > 0 and _job_balance_accum >= village_ai_interval * 2:
		_job_balance_accum = 0
		_balance_village_jobs()
	_life_repro_accum += 1
	var life := _life()
	var repro_interval: int = int(life.config.get("reproduction_check_interval_ticks", 180)) if life else 180
	if life and repro_interval > 0 and _life_repro_accum >= repro_interval:
		_life_repro_accum = 0
		life.tick_reproduction(self, village_manager)
	var civ := _civ()
	if civ and village_manager:
		civ.tick(village_manager, sim_tick_count)
	var disasters := _disasters()
	if disasters and village_manager:
		disasters.tick(village_manager, self, sim_tick_count)
	EventBus.sim_tick.emit(sim_tick_count)

func _update_crop_growth(entity: SimEntity, dt: float) -> void:
	if entity.growth_time <= 0.0:
		return
	var rate := 1.0
	if world_manager:
		var tile: WorldTile = world_manager.get_world_data().get_tile(int(entity.position.x), int(entity.position.y))
		if tile:
			rate = 0.55 + tile.fertility * 0.9
	entity.growth_progress = minf(entity.growth_progress + dt / entity.growth_time * rate, 1.0)

func _civ() -> Node:
	return get_node_or_null("/root/CivilizationManager")

func _life() -> Node:
	return get_node_or_null("/root/LifeManager")

func _disasters() -> Node:
	return get_node_or_null("/root/DisasterManager")

func _ai_tick(dt: float) -> void:
	var cam_center := _get_camera_center_tiles()
	var full_cap := GameConfig.full_ai_cap
	var full_radius_sq := GameConfig.full_ai_radius * GameConfig.full_ai_radius
	var candidates: Array = []
	for id in entities:
		var entity: SimEntity = entities[id]
		if not entity.alive or not entity.is_mobile():
			continue
		if entity.is_human():
			_ai_decide(entity, dt)
			continue
		var dist_sq := entity.position.distance_squared_to(cam_center)
		candidates.append({"id": id, "dist_sq": dist_sq})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["dist_sq"]) < float(b["dist_sq"])
	)

	var full_count := 0
	for entry in candidates:
		var entity: SimEntity = entities[entry["id"]]
		var use_full_ai := full_count < full_cap and float(entry["dist_sq"]) <= full_radius_sq
		if use_full_ai:
			_ai_animal_decide(entity, dt)
			full_count += 1
		else:
			_ai_wander_only(entity, dt)
	_check_border_trespass()

func _ai_wander_only(entity: SimEntity, dt: float) -> void:
	if not entity.has_target or entity.position.distance_to(entity.target_position) < 2.0:
		entity.target_position = _pick_wander_target(entity)
		entity.has_target = true
	_move_toward(entity, entity.target_position, dt)

func _update_needs(entity: SimEntity, dt: float) -> void:
	entity.hunger = minf(entity.hunger + entity.hunger_rate * dt, 1.0)
	entity.thirst = minf(entity.thirst + entity.thirst_rate * dt, 1.0)

	var tile_temp := _get_tile_temperature(entity)
	var cold_factor := 1.0 - tile_temp
	entity.warmth = maxf(entity.warmth - entity.warmth_decay * cold_factor * dt, 0.0)

	if entity.home_building_id >= 0 and entities.has(entity.home_building_id):
		var home: SimEntity = entities[entity.home_building_id]
		if home.completed and home.warmth_bonus > 0.0:
			if entity.position.distance_to(home.position) < 12.0:
				entity.warmth = minf(entity.warmth + home.warmth_bonus * dt, 1.0)

	if entity.is_human() and entity.village_id >= 0:
		if entity.hunger > 0.8 or entity.thirst > 0.82:
			_try_village_stockpile_rations(entity, 0.45, 0.3)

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
	var season_mod := TimeManager.get_temperature_modifier()
	return clampf(tile.temperature + season_mod, 0.0, 1.0)

func _ai_decide(entity: SimEntity, dt: float) -> void:
	if not entity.is_human():
		_ai_animal_decide(entity, dt)
		return
	if entity.village_id >= 0 and village_manager:
		var home: VillageManager.Village = village_manager.get_village(entity.village_id)
		if home and (entity.hunger > 0.6 or entity.thirst > 0.55):
			var reach: float = home.territory_radius
			if home.has_law("communal_stores"):
				reach = home.territory_radius * 2.5
			if entity.position.distance_to(home.center) > reach * 0.45:
				_move_toward(entity, home.center, dt)
				return
	if entity.thirst > 0.5:
		if _try_village_stockpile_rations(entity, 0.0, 0.35):
			return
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
				entity.thirst = maxf(entity.thirst - food.hydration * 0.5, 0.0)
				_remove_entity(food_id)
			return
		if _try_village_stockpile_rations(entity, 0.4, 0.15):
			return
		if _can_village_fish(entity.village_id) and _try_fish_personal(entity, dt):
			return

	if entity.village_id >= 0 and village_manager and entity.hunger < 0.6:
		var home_village: VillageManager.Village = village_manager.get_village(entity.village_id)
		if home_village and int(home_village.stockpile.get("wood", 0)) < 8:
			var tree_id := _find_nearest_tree(entity)
			if tree_id >= 0:
				var tree: SimEntity = entities[tree_id]
				_move_toward(entity, tree.position, dt)
				if entity.position.distance_to(tree.position) < 4.0:
					village_manager.deposit(entity.village_id, "wood", GameConfig.TREE_WOOD_YIELD)
					_remove_entity(tree_id)
				return

	if entity.warmth < 0.3:
		var shelter_id := _find_nearest_shelter(entity)
		if shelter_id >= 0:
			var shelter: SimEntity = entities[shelter_id]
			_move_toward(entity, shelter.position, dt)
			if entity.position.distance_to(shelter.position) < 6.0:
				_enter_shelter(entity, shelter)
			return

	if entity.job in ["raider", "kidnapper"] and entity.raid_target_village_id >= 0 and village_manager:
		var target_village: VillageManager.Village = village_manager.get_village(entity.raid_target_village_id)
		if target_village == null:
			entity.job = ""
			entity.raid_target_village_id = -1
		else:
			_move_toward(entity, target_village.center, dt)
			if entity.position.distance_to(target_village.center) < 12.0:
				_try_resolve_raid(entity.village_id, entity.raid_target_village_id)
			return

	var jobs := _jobs()
	var effective_job: String = entity.job
	var life := _life()
	if life and life.is_child(entity) and entity.village_id >= 0:
		effective_job = life.get_child_work_job(entity, entities)
		entity.job = effective_job
	var work: String = jobs.get_work_type(effective_job) if jobs else ""
	if work == "":
		# Legacy job ids before jobs.json
		match entity.job:
			"farmer":
				work = "farm"
			"hunter":
				work = "hunt"
			"collector", "woodcutter", "gatherer":
				work = "gather"
			"builder":
				work = "build"
			"researcher", "trader", "soldier", "leader":
				work = "patrol"
	match work:
		"farm":
			if entity.village_id >= 0:
				_do_farm_work(entity, dt)
			return
		"hunt":
			_do_hunt_work(entity, dt)
			return
		"gather":
			_do_gather_work(entity, dt)
			return
		"fish":
			_do_fish_work(entity, dt)
			return
		"build":
			if entity.village_id >= 0:
				_do_builder_work(entity, dt)
			return
		"boat_build":
			if entity.village_id >= 0:
				_do_boat_build_work(entity, dt)
			return
		"horse_train":
			if entity.village_id >= 0:
				_do_horse_train_work(entity, dt)
			return
		"cart_build":
			if entity.village_id >= 0:
				_do_cart_build_work(entity, dt)
			return
		"travel":
			if entity.village_id >= 0:
				_do_travel_work(entity, dt)
			return
		"guard_patrol":
			if entity.village_id >= 0:
				_do_guard_patrol_work(entity, dt)
			return
		"smith":
			if entity.village_id >= 0:
				_do_blacksmith_work(entity, dt)
			return
		"mine":
			if entity.village_id >= 0:
				_do_mine_work(entity, dt)
			return
		"work":
			if entity.village_id >= 0:
				_do_worker_work(entity, dt)
			return
		"leader", "patrol":
			if entity.village_id >= 0:
				if entity.job == "soldier" and _village_has_building_type(entity.village_id, "guard_outpost"):
					_do_guard_patrol_work(entity, dt)
				else:
					_do_patrol_work(entity, dt)
			return
		"beg":
			_do_beggar_work(entity, dt)
			return
		"crime":
			if entity.village_id >= 0:
				_do_criminal_work(entity, dt)
			return

	if not entity.has_target or entity.position.distance_to(entity.target_position) < 2.0:
		entity.target_position = _pick_wander_target(entity)
		entity.has_target = true
	_move_toward(entity, entity.target_position, dt)

func _ai_animal_decide(entity: SimEntity, dt: float) -> void:
	if entity.is_boat() or entity.is_cart():
		_ai_wander_only(entity, dt)
		return
	if entity.is_horse():
		_ai_horse_wander(entity, dt)
		return
	if entity.is_dog():
		_ai_dog_behavior(entity, dt)
		return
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
	_ai_wander_only(entity, dt)

func _ai_horse_wander(entity: SimEntity, dt: float) -> void:
	if entity.village_id >= 0:
		var ranch := _find_nearest_completed_building(entity.village_id, "horse_ranch", entity.position)
		if ranch == null:
			ranch = _find_nearest_completed_building(entity.village_id, "stables", entity.position)
		if ranch and entity.position.distance_to(ranch.position) > 20.0:
			_move_toward(entity, ranch.position, dt)
			return
	_ai_wander_only(entity, dt)

func _ai_dog_behavior(entity: SimEntity, dt: float) -> void:
	if entity.village_id >= 0:
		var intruder := _find_territory_intruder_for_dog(entity)
		if intruder != null:
			_move_toward(entity, intruder.position, dt)
			return
	var master := _find_dog_master(entity)
	if master != null:
		var dist := entity.position.distance_to(master.position)
		if dist > 10.0:
			_move_toward(entity, master.position, dt)
			return
		if dist > 3.0:
			_move_toward(entity, master.position, dt * 0.5)
			return
	_ai_wander_only(entity, dt)

func _find_dog_master(dog: SimEntity) -> SimEntity:
	var best: SimEntity = null
	var best_dist := 48.0
	for id in entities:
		var human: SimEntity = entities[id]
		if not human.is_human() or not human.alive:
			continue
		if dog.village_id >= 0 and human.village_id != dog.village_id:
			continue
		var dist := dog.position.distance_to(human.position)
		if dist < best_dist:
			best_dist = dist
			best = human
	return best

func _find_territory_intruder_for_dog(dog: SimEntity) -> SimEntity:
	if dog.village_id < 0 or village_manager == null:
		return null
	var village: VillageManager.Village = village_manager.get_village(dog.village_id)
	if village == null:
		return null
	var civ := _civ()
	var social := _social()
	var best: SimEntity = null
	var best_dist := 64.0
	for id in entities:
		var other: SimEntity = entities[id]
		if not other.is_human() or not other.alive:
			continue
		if other.village_id == dog.village_id:
			continue
		if not village.contains_point(other.position):
			continue
		if civ and civ.can_enter_territory(other.village_id, village, social, other, _active_raids):
			continue
		var dist := dog.position.distance_to(other.position)
		if dist < best_dist:
			best_dist = dist
			best = other
	return best

func _is_huntable_animal(entity: SimEntity) -> bool:
	return entity.alive and entity.entity_type == SimEntity.EntityType.ANIMAL and not entity.is_domestic_animal()

func _enter_shelter(entity: SimEntity, shelter: SimEntity) -> void:
	if shelter.occupants.size() >= shelter.shelter_capacity:
		return
	entity.home_building_id = shelter.id
	entity.warmth = minf(entity.warmth + 0.3, 1.0)
	if entity.id not in shelter.occupants:
		shelter.occupants.append(entity.id)

func _check_border_trespass() -> void:
	if village_manager == null:
		return
	var social := _social()
	var civ := _civ()
	for id in entities:
		var entity: SimEntity = entities[id]
		if not entity.is_human() or not entity.alive or entity.village_id < 0:
			continue
		for vid in village_manager.villages:
			if vid == entity.village_id:
				continue
			var village: VillageManager.Village = village_manager.get_village(vid)
			if village and village.contains_point(entity.position):
				if civ and civ.ignores_trespass(village):
					break
				if civ and civ.has_closed_borders(village):
					if civ.can_enter_territory(
						entity.village_id, village, social, entity, _active_raids
					):
						break
					if civ.allows_slavery(village):
						_try_capture_intruder(vid, entity)
					if social:
						social.on_border_violation(entity.village_id, vid, sim_tick_count)
					break
				if social:
					social.on_border_trespass(entity.village_id, vid, sim_tick_count)
				break

func _village_ai_tick() -> void:
	if village_manager == null:
		return
	var social := _social()
	var civ := _civ()
	var society := _society()
	for vid in village_manager.villages:
		var village: VillageManager.Village = village_manager.get_village(vid)
		if village == null:
			continue
		if society and not society.wants_raiding(village):
			continue
		if civ and not civ.can_launch_raid(village):
			continue
		if sim_tick_count < village.raid_cooldown_until_tick:
			continue
		if village.mood == "raiding":
			continue
		var member_count: int = village_manager.get_live_member_count(vid)
		if social == null:
			continue
		if member_count < int(social.config.get("raid_min_members", 2)):
			continue
		if get_human_count() < int(social.config.get("raid_world_min_population", 12)):
			continue
		var grace: int = int(social.config.get("raid_grace_ticks", 1200))
		var small_grace: int = int(social.config.get("raid_grace_small_ticks", 2400))
		var grace_limit: int = small_grace if member_count < 8 else grace
		if grace_limit > 0 and sim_tick_count - village.founded_at_tick < grace_limit:
			continue
		var food_need: int = int(social.config.get("raid_food_need_threshold", 8))
		var food_mult: float = society.get_raid_food_threshold_mult(village) if society else 1.0
		var food_stock: int = int(village.stockpile.get("food", 0))
		if food_stock >= int(food_need * food_mult):
			continue
		if society and randf() > society.get_raid_chance(village):
			continue
		var target_id: int = social.find_raid_target(vid, village_manager)
		if target_id < 0:
			continue
		_start_raid(vid, target_id)

func _start_raid(attacker_id: int, defender_id: int) -> void:
	if village_manager == null:
		return
	var social := _social()
	var society := _society()
	var village: VillageManager.Village = village_manager.get_village(attacker_id)
	if village == null:
		return
	var party_size: int = int(social.config.get("raid_party_size", 3)) if social else 3
	var raid_job := "kidnapper" if society and society.get_kidnap_chance(village) >= 0.55 else "raider"
	var assigned := 0
	for member_id in village.member_ids:
		if assigned >= party_size:
			break
		if not entities.has(member_id):
			continue
		var entity: SimEntity = entities[member_id]
		if not entity.is_human() or not entity.alive:
			continue
		entity.job = raid_job
		entity.raid_target_village_id = defender_id
		assigned += 1
	if assigned == 0:
		return
	village.mood = "raiding"
	_active_raids[attacker_id] = defender_id
	EventBus.raid_started.emit(attacker_id, defender_id)

func _try_resolve_raid(attacker_id: int, defender_id: int) -> void:
	if _active_raids.get(attacker_id, -1) != defender_id:
		return
	_active_raids.erase(attacker_id)
	if village_manager == null:
		return
	var social := _social()
	var society := _society()
	var attacker: VillageManager.Village = village_manager.get_village(attacker_id)
	var defender: VillageManager.Village = village_manager.get_village(defender_id)
	var max_steal: int = int(social.config.get("raid_food_steal_max", 5)) if social else 5
	var defense: int = village_manager.get_defense_rating(defender_id) if village_manager else 0
	if defense > 0:
		max_steal = maxi(0, int(round(float(max_steal) * (1.0 - clampf(float(defense) * 0.12, 0.0, 0.7)))))
	var stolen: int = village_manager.withdraw(defender_id, "food", max_steal)
	if stolen > 0:
		village_manager.deposit(attacker_id, "food", stolen)
	if society and attacker and society.get_priority(attacker, "collecting") >= 0.6:
		var wood_stolen: int = village_manager.withdraw(defender_id, "wood", 2)
		if wood_stolen > 0:
			village_manager.deposit(attacker_id, "wood", wood_stolen)
	if society and attacker and randf() < society.get_kidnap_chance(attacker):
		_try_kidnap_prisoner(attacker_id, defender_id)
	if attacker and defender:
		var chronicle := get_node_or_null("/root/ChronicleManager")
		if chronicle:
			chronicle.log_raid(attacker.name, defender.name, stolen)
	if social:
		social.on_raid(attacker_id, defender_id, stolen)
	var casualty_chance: float = float(social.config.get("raid_casualty_chance", 0.12)) if social else 0.12
	if defense > 0:
		casualty_chance *= maxf(0.35, 1.0 - float(defense) * 0.04)
	if randf() < casualty_chance:
		_raid_casualty(attacker_id, defender_id)
	var cooldown: int = int(social.config.get("raid_cooldown_ticks", 300)) if social else 300
	if attacker:
		attacker.raid_cooldown_until_tick = sim_tick_count + cooldown
		attacker.mood = "peaceful"
	village_manager.clear_raiders(attacker_id)

func _raid_casualty(attacker_id: int, defender_id: int) -> void:
	var pool: Array = []
	for vid in [attacker_id, defender_id]:
		if not village_manager.villages.has(vid):
			continue
		for member_id in village_manager.villages[vid].member_ids:
			if entities.has(member_id):
				var entity: SimEntity = entities[member_id]
				if entity.is_human() and entity.alive:
					pool.append(entity)
	if pool.is_empty():
		return
	var victim: SimEntity = pool[randi() % pool.size()]
	_kill_entity(victim, "raid")

func _pick_wander_target(entity: SimEntity) -> Vector2:
	for _attempt in 12:
		var candidate := entity.position + Vector2(randf_range(-30, 30), randf_range(-30, 30))
		if not is_position_walkable(int(candidate.x), int(candidate.y)):
			continue
		if not _can_entity_enter_position(entity, candidate):
			continue
		if _should_prefer_paths(entity):
			var path_candidate := _find_nearby_path_tile(entity.position, 18)
			if path_candidate != Vector2.INF and randf() < 0.65 and _can_entity_enter_position(entity, path_candidate):
				return path_candidate
		return candidate
	return entity.position

func _can_entity_enter_position(entity: SimEntity, pos: Vector2) -> bool:
	if village_manager == null:
		return true
	var civ := _civ()
	if civ == null:
		return true
	var social := _social()
	for vid in village_manager.villages:
		if entity.village_id == vid:
			continue
		var village: VillageManager.Village = village_manager.get_village(vid)
		if village and village.contains_point(pos):
			if not civ.can_enter_territory(
				entity.village_id, village, social, entity, _active_raids
			):
				return false
	return true

func _should_prefer_paths(entity: SimEntity) -> bool:
	if entity.job == "trader" or entity.uses_cart:
		return true
	if entity.village_id >= 0 and village_manager:
		var village: VillageManager.Village = village_manager.get_village(entity.village_id)
		if village and village.has_skill("road_networks"):
			return true
	return false

func _find_nearby_path_tile(origin: Vector2, radius: int) -> Vector2:
	if world_manager == null:
		return Vector2.INF
	var best := Vector2.INF
	var best_score := -1.0
	var ox := int(origin.x)
	var oy := int(origin.y)
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var wx := ox + dx
			var wy := oy + dy
			if not is_position_walkable(wx, wy):
				continue
			var tile: WorldTile = world_manager.get_world_data().get_tile(wx, wy)
			var score := PathSystemScript.preference_bonus(tile)
			if score > best_score:
				best_score = score
				best = Vector2(wx, wy)
	return best

func _move_toward(entity: SimEntity, target: Vector2, dt: float) -> void:
	var speed := _entity_move_speed(entity)
	var best_pos := entity.position
	var best_score := -INF
	var dirs: Array = [
		(target - entity.position).normalized(),
		Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1),
		Vector2(1, 1).normalized(), Vector2(-1, 1).normalized(),
		Vector2(1, -1).normalized(), Vector2(-1, -1).normalized(),
	]
	for dir in dirs:
		if dir == Vector2.ZERO:
			continue
		var candidate := entity.position + (dir as Vector2).normalized() * speed * dt
		var wx := int(candidate.x)
		var wy := int(candidate.y)
		if not is_position_walkable(wx, wy):
			continue
		if not _can_entity_enter_position(entity, candidate):
			continue
		var toward := 1.0 - clampf(candidate.distance_to(target) / maxf(1.0, entity.position.distance_to(target)), 0.0, 1.0)
		var tile: WorldTile = _get_tile(wx, wy)
		var score := toward * 3.0 + PathSystemScript.preference_bonus(tile)
		if score > best_score:
			best_score = score
			best_pos = candidate
	if best_pos != entity.position:
		entity.position = best_pos
		_spatial_grid.update_position(entity.id, entity.position)
		_needs_redraw = true
		_wear_path_for_entity(entity, int(best_pos.x), int(best_pos.y))

func _entity_move_speed(entity: SimEntity) -> float:
	var speed := entity.speed
	var tile: WorldTile = _get_tile(int(entity.position.x), int(entity.position.y))
	speed *= PathSystemScript.speed_multiplier(tile)
	if entity.uses_cart:
		speed *= 1.0 + GameConfig.CART_SPEED_BONUS
	elif entity.mount_trained:
		speed *= 1.0 + GameConfig.HORSE_SPEED_BONUS
	return speed

func _get_tile(wx: int, wy: int) -> WorldTile:
	if world_manager == null:
		return null
	return world_manager.get_world_data().get_tile(wx, wy)

func _wear_path_for_entity(entity: SimEntity, wx: int, wy: int) -> void:
	if world_manager == null:
		return
	var tile: WorldTile = _get_tile(wx, wy)
	if tile == null:
		return
	var amount := GameConfig.PATH_WEAR_PER_STEP
	if entity.job == "trader":
		amount *= GameConfig.PATH_WEAR_TRADER_MULT
	if entity.uses_cart:
		amount *= GameConfig.PATH_WEAR_CART_MULT
	var has_roads := false
	if entity.village_id >= 0 and village_manager:
		var village: VillageManager.Village = village_manager.get_village(entity.village_id)
		if village and village.has_skill("road_networks"):
			has_roads = true
	if PathSystemScript.wear(tile, amount, has_roads):
		_mark_path_tile_dirty(wx, wy)

func _mark_path_tile_dirty(wx: int, wy: int) -> void:
	if world_manager == null:
		return
	var cx: int = int(wx / GameConfig.CHUNK_SIZE)
	var cy: int = int(wy / GameConfig.CHUNK_SIZE)
	var lx: int = wx % GameConfig.CHUNK_SIZE
	var ly: int = wy % GameConfig.CHUNK_SIZE
	EventBus.chunk_dirty.emit(cx, cy, lx, ly)

func is_position_walkable(wx: int, wy: int) -> bool:
	if world_manager == null:
		return true
	if not world_manager.is_walkable(wx, wy):
		return false
	return not _has_blocking_entity_at(wx, wy)

func _has_blocking_entity_at(wx: int, wy: int) -> bool:
	return _spatial_grid.has_blocking_at(wx, wy, entities)

func _building_half_tiles(size: float) -> int:
	return int(size / GameConfig.TILE_SIZE / 2) + 1

func _footprint_tiles_blocked(pos: Vector2, building_size: float, ignore_id: int = -1) -> bool:
	var half := _building_half_tiles(building_size)
	var cx := int(pos.x)
	var cy := int(pos.y)
	for dy in range(-half, half + 1):
		for dx in range(-half, half + 1):
			var wx := cx + dx
			var wy := cy + dy
			if world_manager and not world_manager.is_walkable(wx, wy):
				return true
			for entity_id in _spatial_grid.query_near(pos, float(half + 2)):
				if entity_id == ignore_id:
					continue
				var other: SimEntity = entities[entity_id]
				if other.entity_type == SimEntity.EntityType.TREE:
					if int(other.position.x) == wx and int(other.position.y) == wy:
						return true
				if other.is_building():
					var other_half := _building_half_tiles(other.size)
					if absi(int(other.position.x) - wx) <= other_half and absi(int(other.position.y) - wy) <= other_half:
						return true
	return false

func can_place_building(pos: Vector2, building_size: float) -> bool:
	return not _footprint_tiles_blocked(pos, building_size)

func can_place_building_type(building_id: String, pos: Vector2) -> bool:
	if not building_defs.has(building_id):
		return false
	var def: Dictionary = building_defs[building_id]
	var building_size: float = def.get("size", 12)
	if _footprint_tiles_blocked(pos, building_size):
		return false
	if bool(def.get("requires_water_adjacent", false)):
		if not _has_adjacent_water(int(pos.x), int(pos.y)):
			return false
	return true

func get_building_defs() -> Dictionary:
	return building_defs

func _find_nearest_food(entity: SimEntity) -> int:
	return _spatial_grid.query_nearest_id(
		entity.position,
		entities,
		80.0,
		func(other: SimEntity) -> bool:
			if other.is_consumable() and other.entity_type == SimEntity.EntityType.FOOD:
				return true
			if other.is_crop_mature():
				return _can_use_crop(entity, other)
			return false
	)

func _find_nearest_tree(entity: SimEntity) -> int:
	return _spatial_grid.query_nearest_id(
		entity.position,
		entities,
		80.0,
		func(other: SimEntity) -> bool: return other.entity_type == SimEntity.EntityType.TREE
	)

func _try_village_stockpile_rations(entity: SimEntity, hunger_relief: float, thirst_relief: float) -> bool:
	if hunger_relief <= 0.0 and thirst_relief <= 0.0:
		return false
	if entity.village_id < 0 or village_manager == null:
		return false
	var village: VillageManager.Village = village_manager.get_village(entity.village_id)
	if village == null:
		return false
	var communal: bool = village.has_law("communal_stores")
	if not communal and entity.position.distance_to(village.center) > village.territory_radius:
		return false
	if int(village.stockpile.get("food", 0)) <= 0:
		return false
	var withdrawn: int = village_manager.withdraw(entity.village_id, "food", 1)
	if withdrawn <= 0:
		return false
	if hunger_relief > 0.0:
		entity.hunger = maxf(entity.hunger - hunger_relief, 0.0)
	if thirst_relief > 0.0:
		entity.thirst = maxf(entity.thirst - thirst_relief, 0.0)
	return true

func _find_nearest_water(entity: SimEntity) -> Vector2:
	if world_manager == null:
		return Vector2.INF
	var best: Vector2 = Vector2.INF
	var best_dist := INF
	var search_radius := GameConfig.water_search_radius
	if entity.is_human() and entity.village_id >= 0:
		search_radius = int(search_radius * 1.35)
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
				if not is_position_walkable(wx, wy):
					continue
				var dist := entity.position.distance_to(Vector2(wx, wy))
				if dist < best_dist:
					best_dist = dist
					best = Vector2(wx, wy)
	return best

func _is_water_biome(biome_id: String) -> bool:
	return biome_id in ["shallow_water", "deep_ocean", "beach"]

func _has_adjacent_water(wx: int, wy: int) -> bool:
	if world_manager == null:
		return false
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			var tile: WorldTile = world_manager.get_world_data().get_tile(wx + dx, wy + dy)
			if tile != null and _is_water_biome(tile.biome_id):
				return true
	return false

func _find_nearest_fishing_spot(entity: SimEntity) -> Vector2:
	if world_manager == null:
		return Vector2.INF
	var dock: SimEntity = _find_nearest_fishing_dock(entity.village_id, entity.position)
	if dock:
		var dock_spot := _find_walkable_adjacent_to_water(int(dock.position.x), int(dock.position.y), 3)
		if dock_spot != Vector2.INF:
			return dock_spot
	var best: Vector2 = Vector2.INF
	var best_dist := INF
	var search_radius := GameConfig.water_search_radius
	var ex := int(entity.position.x)
	var ey := int(entity.position.y)
	for dy in range(-search_radius, search_radius + 1):
		for dx in range(-search_radius, search_radius + 1):
			var wx := ex + dx
			var wy := ey + dy
			if not is_position_walkable(wx, wy):
				continue
			if not _has_adjacent_water(wx, wy):
				continue
			var dist := entity.position.distance_to(Vector2(wx, wy))
			if dist < best_dist:
				best_dist = dist
				best = Vector2(wx, wy)
	return best

func _can_village_fish(village_id: int) -> bool:
	if village_id < 0 or village_manager == null:
		return false
	var village: VillageManager.Village = village_manager.get_village(village_id)
	if village == null:
		return false
	return village.has_skill("fishing")

func _fish_cooldown_ready(entity_id: int) -> bool:
	var cooldown_ticks: int = int(GameConfig.FISH_COOLDOWN * GameConfig.sim_tick_rate)
	var last_tick: int = fish_cooldowns.get(entity_id, -cooldown_ticks)
	return sim_tick_count - last_tick >= cooldown_ticks

func _mark_fish_cooldown(entity_id: int) -> void:
	fish_cooldowns[entity_id] = sim_tick_count

func _fish_yield(entity: SimEntity, job_id: String = "fisher", at_dock: bool = false) -> int:
	var jobs := _jobs()
	var amount: int = GameConfig.FISH_FOOD_YIELD
	if jobs:
		amount = maxi(1, int(round(float(amount) * _work_output_multiplier(entity, job_id))))
	if at_dock:
		amount += 1
	if entity.village_id >= 0 and _village_boat_count(entity.village_id) > 0:
		amount += 1
	return amount

func _is_fishing_at_dock(entity: SimEntity, spot: Vector2) -> bool:
	var dock: SimEntity = _find_nearest_fishing_dock(entity.village_id, entity.position)
	if dock == null:
		return false
	return dock.position.distance_to(spot) <= 6.0

func _find_walkable_adjacent_to_water(center_x: int, center_y: int, radius: int) -> Vector2:
	for r in range(radius + 1):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var wx := center_x + dx
				var wy := center_y + dy
				if not is_position_walkable(wx, wy):
					continue
				if _has_adjacent_water(wx, wy):
					return Vector2(wx, wy)
	return Vector2.INF

func _try_fish_personal(entity: SimEntity, dt: float) -> bool:
	var spot: Vector2 = _find_nearest_fishing_spot(entity)
	if spot == Vector2.INF:
		return false
	_move_toward(entity, spot, dt)
	if entity.position.distance_to(spot) > 3.5:
		return true
	if not _fish_cooldown_ready(entity.id):
		return true
	entity.hunger = maxf(entity.hunger - 0.4, 0.0)
	_mark_fish_cooldown(entity.id)
	_award_job_xp(entity, "fisher")
	return true

func _do_fish_work(entity: SimEntity, dt: float) -> void:
	if not _can_village_fish(entity.village_id):
		_ai_wander_only(entity, dt)
		return
	var spot: Vector2 = _find_nearest_fishing_spot(entity)
	if spot == Vector2.INF:
		_ai_wander_only(entity, dt)
		return
	_move_toward(entity, spot, dt)
	if entity.position.distance_to(spot) > 3.5:
		return
	if not _fish_cooldown_ready(entity.id):
		return
	if village_manager == null or entity.village_id < 0:
		return
	var yield_amt: int = _fish_yield(entity, "fisher", _is_fishing_at_dock(entity, spot))
	village_manager.deposit(entity.village_id, "food", yield_amt)
	_mark_fish_cooldown(entity.id)
	_award_job_xp(entity, "fisher")

func _find_nearest_shelter(entity: SimEntity) -> int:
	return _spatial_grid.query_nearest_id(
		entity.position,
		entities,
		80.0,
		func(other: SimEntity) -> bool:
			return (
				other.is_building()
				and other.building_type == "hut"
				and other.completed
				and other.occupants.size() < other.shelter_capacity
			)
	)

func _do_farm_work(entity: SimEntity, dt: float) -> void:
	var crop_id := _find_nearest_mature_crop(entity)
	if crop_id >= 0:
		var crop: SimEntity = entities[crop_id]
		_move_toward(entity, crop.position, dt)
		if entity.position.distance_to(crop.position) < 4.0 and village_manager and entity.village_id >= 0:
			var yield_amt: int = crop.crop_yield
			var civ := _civ()
			var village: VillageManager.Village = village_manager.get_village(entity.village_id)
			if civ and village:
				yield_amt = civ.get_farm_deposit_amount(village)
			yield_amt = maxi(1, yield_amt)
			yield_amt = maxi(1, int(round(float(yield_amt) * _work_output_multiplier(entity, "farmer"))))
			var added: int = village_manager.deposit(entity.village_id, "food", yield_amt)
			if added > 0:
				_remove_entity(crop_id)
				_award_job_xp(entity, "farmer")
		return
	var target_farm: SimEntity = _find_nearest_farm(entity)
	if target_farm == null:
		return
	_move_toward(entity, target_farm.position, dt)
	if entity.position.distance_to(target_farm.position) < 8.0:
		var cooldown_ticks: int = int(GameConfig.FARM_COOLDOWN * GameConfig.sim_tick_rate)
		var last_tick: int = farm_cooldowns.get(target_farm.id, -cooldown_ticks)
		if sim_tick_count - last_tick >= cooldown_ticks:
			if village_manager and target_farm.village_id >= 0:
				var village: VillageManager.Village = village_manager.get_village(target_farm.village_id)
				var yield_amt: int = GameConfig.FARM_STOCKPILE_YIELD
				var civ := _civ()
				if civ and village:
					yield_amt = civ.get_farm_deposit_amount(village)
				var disasters := _disasters()
				if disasters and disasters.has_method("get_farm_yield_multiplier"):
					yield_amt = maxi(1, int(round(yield_amt * disasters.get_farm_yield_multiplier(target_farm.village_id))))
				var added: int = village_manager.deposit(
					target_farm.village_id, "food", maxi(1, int(round(float(yield_amt) * _work_output_multiplier(entity, "farmer"))))
				)
				if added > 0:
					farm_cooldowns[target_farm.id] = sim_tick_count
					_award_job_xp(entity, "farmer")

func _award_job_xp(entity: SimEntity, job_id: String) -> void:
	var jobs := _jobs()
	if jobs == null or not jobs.has_method("award_job_xp"):
		return
	var base_amount: int = int(jobs.config.get("xp_per_action", 1))
	var life := _life()
	var amount: int = life.get_xp_amount(base_amount, entity) if life else base_amount
	jobs.award_job_xp(entity, job_id, amount)

func _work_output_multiplier(entity: SimEntity, job_id: String = "") -> float:
	if entity.is_slave:
		var social := _social()
		return float(social.config.get("slave_work_multiplier", 0.6)) if social else 0.6
	var life := _life()
	if life and life.is_child(entity):
		return life.get_work_multiplier(entity)
	var jobs := _jobs()
	if jobs == null:
		return 1.0
	if job_id != "":
		return jobs.get_level_multiplier(entity, job_id)
	return jobs.get_level_multiplier(entity)

func _find_nearest_farm(entity: SimEntity) -> SimEntity:
	var farm_id := _spatial_grid.query_nearest_id(
		entity.position,
		entities,
		120.0,
		func(building: SimEntity) -> bool:
			return (
				building.is_building()
				and building.building_type == "farm"
				and building.village_id == entity.village_id
				and building.completed
			)
	)
	if farm_id < 0:
		return null
	return entities[farm_id]

func _find_nearest_mature_crop(entity: SimEntity) -> int:
	return _spatial_grid.query_nearest_id(
		entity.position,
		entities,
		72.0,
		func(other: SimEntity) -> bool:
			return other.is_crop_mature() and _can_use_crop(entity, other)
	)

func _can_use_crop(entity: SimEntity, crop: SimEntity) -> bool:
	if not crop.is_crop_mature():
		return false
	if entity.village_id < 0 or village_manager == null:
		return true
	var village: VillageManager.Village = village_manager.get_village(entity.village_id)
	var civ := _civ()
	if village == null or civ == null:
		return true
	return civ.knows_crop(village, crop.subtype)

func _find_nearest_animal(entity: SimEntity) -> int:
	return _spatial_grid.query_nearest_id(
		entity.position,
		entities,
		72.0,
		func(other: SimEntity) -> bool: return _is_huntable_animal(other)
	)

func _find_nearest_completed_building(village_id: int, building_type: String, from_pos: Vector2) -> SimEntity:
	var best: SimEntity = null
	var best_dist := INF
	for id in entities:
		var building: SimEntity = entities[id]
		if not building.is_building() or not building.completed or building.village_id != village_id:
			continue
		if building.building_type != building_type:
			continue
		var dist := from_pos.distance_to(building.position)
		if dist < best_dist:
			best_dist = dist
			best = building
	return best

func _find_nearest_fishing_dock(village_id: int, from_pos: Vector2) -> SimEntity:
	return _find_nearest_completed_building(village_id, "fishing_dock", from_pos)

func _village_boat_count(village_id: int) -> int:
	var count := 0
	for id in entities:
		var entity: SimEntity = entities[id]
		if entity.is_boat() and entity.village_id == village_id and entity.alive:
			count += 1
	return count

func _is_on_water_tile(pos: Vector2) -> bool:
	if world_manager == null:
		return false
	var tile: WorldTile = world_manager.get_world_data().get_tile(int(pos.x), int(pos.y))
	if tile == null:
		return false
	return _is_water_biome(tile.biome_id)

func _find_boat_spawn_near_yard(yard: SimEntity) -> Vector2:
	var best := Vector2.INF
	var best_dist := INF
	var yx := int(yard.position.x)
	var yy := int(yard.position.y)
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var wx := yx + dx
			var wy := yy + dy
			if not _is_on_water_tile(Vector2(wx, wy)):
				continue
			var dist := yard.position.distance_to(Vector2(wx, wy))
			if dist < best_dist:
				best_dist = dist
				best = Vector2(wx, wy)
	return best

func spawn_boat(pos: Vector2, village_id: int = -1) -> SimEntity:
	var boat := spawn_entity("BOAT", pos)
	if boat:
		boat.village_id = village_id
	return boat

func _do_boat_build_work(entity: SimEntity, dt: float) -> void:
	var civ := _civ()
	if civ == null or entity.village_id < 0:
		_do_builder_work(entity, dt)
		return
	var village: VillageManager.Village = village_manager.get_village(entity.village_id)
	if village == null or not civ.can_produce_unit(village, "boat"):
		_do_builder_work(entity, dt)
		return
	var yard: SimEntity = _find_nearest_completed_building(entity.village_id, "boatyard", entity.position)
	if yard == null:
		_do_builder_work(entity, dt)
		return
	_move_toward(entity, yard.position, dt)
	if entity.position.distance_to(yard.position) > 7.0:
		return
	if int(village.stockpile.get("wood", 0)) < 4:
		_do_gather_work(entity, dt)
		return
	var build_time: float = yard.production_time
	if build_time <= 0.0:
		build_time = float(building_defs.get("boatyard", {}).get("unit_build_time", 45.0))
	yard.production_time = build_time
	yard.production_unit = "boat"
	yard.production_progress += dt
	if yard.production_progress < build_time:
		return
	yard.production_progress = 0.0
	village_manager.withdraw(entity.village_id, "wood", 4)
	var spawn_pos := _find_boat_spawn_near_yard(yard)
	if spawn_pos == Vector2.INF:
		spawn_pos = yard.position + Vector2(2, 0)
	spawn_boat(spawn_pos, entity.village_id)
	_award_job_xp(entity, "shipwright")
	var chronicle := get_node_or_null("/root/ChronicleManager")
	if chronicle:
		chronicle.log_custom("%s launched a new fishing boat." % village.name)

func spawn_horse(pos: Vector2, village_id: int = -1, trained: bool = false) -> SimEntity:
	var horse := spawn_entity("HORSE", pos)
	if horse:
		horse.village_id = village_id
		horse.mount_trained = trained
	return horse

func spawn_cart(pos: Vector2, village_id: int = -1) -> SimEntity:
	var cart := spawn_entity("CART", pos)
	if cart:
		cart.village_id = village_id
	return cart

func _village_has_building_type(village_id: int, building_type: String) -> bool:
	return _find_nearest_completed_building(village_id, building_type, Vector2.ZERO) != null

func _village_trained_horse_count(village_id: int) -> int:
	var count := 0
	for id in entities:
		var entity: SimEntity = entities[id]
		if entity.is_horse() and entity.village_id == village_id and entity.alive and entity.mount_trained:
			count += 1
	return count

func _village_cart_count(village_id: int) -> int:
	var count := 0
	for id in entities:
		var entity: SimEntity = entities[id]
		if entity.is_cart() and entity.village_id == village_id and entity.alive:
			count += 1
	return count

func _do_horse_train_work(entity: SimEntity, dt: float) -> void:
	var civ := _civ()
	if civ == null or entity.village_id < 0:
		_do_patrol_work(entity, dt)
		return
	var village: VillageManager.Village = village_manager.get_village(entity.village_id)
	if village == null or not civ.has_ability(village, "enables_rideable_horse"):
		_do_patrol_work(entity, dt)
		return
	var ranch: SimEntity = _find_nearest_completed_building(entity.village_id, "horse_ranch", entity.position)
	if ranch == null:
		_do_patrol_work(entity, dt)
		return
	var untrained: SimEntity = _find_nearest_untrained_horse(entity.village_id, entity.position)
	if untrained:
		_move_toward(entity, untrained.position, dt)
		if entity.position.distance_to(untrained.position) > 4.0:
			return
		untrained.production_progress += dt
		if untrained.production_progress >= 12.0:
			untrained.mount_trained = true
			untrained.production_progress = 0.0
			_award_job_xp(entity, "wrangler")
		return
	if not civ.can_produce_unit(village, "horse"):
		_do_patrol_work(entity, dt)
		return
	_move_toward(entity, ranch.position, dt)
	if entity.position.distance_to(ranch.position) > 7.0:
		return
	if int(village.stockpile.get("wood", 0)) < 3:
		_do_gather_work(entity, dt)
		return
	var build_time: float = ranch.production_time
	if build_time <= 0.0:
		build_time = float(building_defs.get("horse_ranch", {}).get("unit_build_time", 50.0))
	ranch.production_time = build_time
	ranch.production_unit = "horse"
	ranch.production_progress += dt
	if ranch.production_progress < build_time:
		return
	ranch.production_progress = 0.0
	village_manager.withdraw(entity.village_id, "wood", 3)
	spawn_horse(ranch.position + Vector2(randf_range(-2, 2), randf_range(-2, 2)), entity.village_id, false)
	_award_job_xp(entity, "wrangler")

func _find_nearest_untrained_horse(village_id: int, from_pos: Vector2) -> SimEntity:
	var best: SimEntity = null
	var best_dist := INF
	for id in entities:
		var horse: SimEntity = entities[id]
		if not horse.is_horse() or horse.village_id != village_id or not horse.alive or horse.mount_trained:
			continue
		var dist := from_pos.distance_to(horse.position)
		if dist < best_dist:
			best_dist = dist
			best = horse
	return best

func _do_cart_build_work(entity: SimEntity, dt: float) -> void:
	var civ := _civ()
	if civ == null or entity.village_id < 0:
		_do_builder_work(entity, dt)
		return
	var village: VillageManager.Village = village_manager.get_village(entity.village_id)
	if village == null or not civ.can_produce_unit(village, "cart"):
		_do_builder_work(entity, dt)
		return
	if _village_trained_horse_count(entity.village_id) < 1:
		_do_patrol_work(entity, dt)
		return
	var stables: SimEntity = _find_nearest_completed_building(entity.village_id, "stables", entity.position)
	if stables == null:
		_do_builder_work(entity, dt)
		return
	_move_toward(entity, stables.position, dt)
	if entity.position.distance_to(stables.position) > 7.0:
		return
	if int(village.stockpile.get("wood", 0)) < 5:
		_do_gather_work(entity, dt)
		return
	var build_time: float = stables.production_time
	if build_time <= 0.0:
		build_time = float(building_defs.get("stables", {}).get("unit_build_time", 40.0))
	stables.production_time = build_time
	stables.production_unit = "cart"
	stables.production_progress += dt
	if stables.production_progress < build_time:
		return
	stables.production_progress = 0.0
	village_manager.withdraw(entity.village_id, "wood", 5)
	spawn_cart(stables.position + Vector2(2, 0), entity.village_id)
	_award_job_xp(entity, "stable_hand")

func _do_travel_work(entity: SimEntity, dt: float) -> void:
	var civ := _civ()
	if civ == null or entity.village_id < 0 or village_manager == null:
		_do_patrol_work(entity, dt)
		return
	var village: VillageManager.Village = village_manager.get_village(entity.village_id)
	if village == null or not village.has_skill("trade_1"):
		_do_patrol_work(entity, dt)
		return
	if _village_cart_count(entity.village_id) > 0:
		entity.uses_cart = true
	if entity.travel_target_village_id < 0:
		entity.travel_target_village_id = civ.find_trade_partner(entity.village_id, village_manager)
		if entity.travel_target_village_id < 0:
			_do_patrol_work(entity, dt)
			return
	var target_village: VillageManager.Village = village_manager.get_village(entity.travel_target_village_id)
	if target_village == null:
		entity.travel_target_village_id = -1
		_do_patrol_work(entity, dt)
		return
	var social := _social()
	if not civ.can_enter_territory(
		entity.village_id, target_village, social, entity, _active_raids
	):
		entity.travel_target_village_id = -1
		_do_patrol_work(entity, dt)
		return
	var route_target := _pick_route_target(entity.position, target_village.center)
	_move_toward(entity, route_target, dt)
	if entity.position.distance_to(target_village.center) > 10.0:
		return
	if civ.try_trade_between(entity.village_id, entity.travel_target_village_id, village_manager, sim_tick_count):
		_award_job_xp(entity, "trader")
	entity.travel_target_village_id = -1

func _pick_route_target(from_pos: Vector2, destination: Vector2) -> Vector2:
	var path_tile := _find_nearby_path_tile(from_pos, 24)
	if path_tile != Vector2.INF and path_tile.distance_to(destination) < from_pos.distance_to(destination) + 8.0:
		return path_tile
	return destination

func _do_guard_patrol_work(entity: SimEntity, dt: float) -> void:
	var village: VillageManager.Village = village_manager.get_village(entity.village_id) if village_manager else null
	var civ := _civ()
	if village and civ and civ.allows_slavery(village):
		var intruder := _find_capturable_intruder(entity.village_id, entity.position)
		if intruder:
			_move_toward(entity, intruder.position, dt)
			if entity.position.distance_to(intruder.position) < 5.0:
				_try_capture_intruder(entity.village_id, intruder, true)
			return
	var outpost: SimEntity = _find_nearest_completed_building(entity.village_id, "guard_outpost", entity.position)
	if outpost == null:
		_do_patrol_work(entity, dt)
		return
	if village == null:
		_do_patrol_work(entity, dt)
		return
	var patrol_target := outpost.position if entity.position.distance_to(village.center) < entity.position.distance_to(outpost.position) else village.center
	var path_near_outpost := _find_nearby_path_tile(outpost.position, int(building_defs.get("guard_outpost", {}).get("patrol_radius", 24)))
	if path_near_outpost != Vector2.INF and randf() < 0.4:
		patrol_target = path_near_outpost
	_move_toward(entity, patrol_target, dt)

func _find_nearest_incomplete_building(village_id: int, from_pos: Vector2) -> SimEntity:
	var best: SimEntity = null
	var best_dist := INF
	for id in entities:
		var building: SimEntity = entities[id]
		if not building.is_building() or building.completed or building.village_id != village_id:
			continue
		var dist := from_pos.distance_to(building.position)
		if dist < best_dist:
			best_dist = dist
			best = building
	return best

func _do_hunt_work(entity: SimEntity, dt: float) -> void:
	var animal_id := _find_nearest_animal(entity)
	if animal_id < 0:
		_ai_wander_only(entity, dt)
		return
	var animal: SimEntity = entities[animal_id]
	_move_toward(entity, animal.position, dt)
	if entity.position.distance_to(animal.position) < 4.0:
		_kill_entity(animal, "hunted")
		if village_manager and entity.village_id >= 0:
			var jobs := _jobs()
			var bonus: int = 0
			if jobs:
				bonus = maxi(0, int(_work_output_multiplier(entity, "hunter")) - 1)
			var food_amt: int = 2 + bonus
			if village_manager.deposit(entity.village_id, "food", food_amt) > 0:
				_award_job_xp(entity, "hunter")

func _do_gather_work(entity: SimEntity, dt: float) -> void:
	if entity.village_id < 0 or village_manager == null:
		_do_collect_work(entity, dt)
		return
	var village: VillageManager.Village = village_manager.get_village(entity.village_id)
	var prefer_wood := int(village.stockpile.get("wood", 0)) < int(village.stockpile.get("food", 0))
	if not prefer_wood and _can_village_fish(entity.village_id) and _find_nearest_fishing_spot(entity) != Vector2.INF:
		_do_fish_work(entity, dt)
		return
	if prefer_wood:
		if _try_woodcut(entity, dt):
			return
	if _try_collect_food(entity, dt):
		return
	_try_woodcut(entity, dt)

func _try_collect_food(entity: SimEntity, dt: float) -> bool:
	var food_id := _spatial_grid.query_nearest_id(
		entity.position,
		entities,
		64.0,
		func(other: SimEntity) -> bool: return other.entity_type == SimEntity.EntityType.FOOD
	)
	if food_id < 0:
		return false
	var food: SimEntity = entities[food_id]
	_move_toward(entity, food.position, dt)
	if entity.position.distance_to(food.position) < 4.0 and village_manager and entity.village_id >= 0:
		var jobs := _jobs()
		var bonus: int = 0
		if jobs:
			bonus = maxi(0, int(_work_output_multiplier(entity, "gatherer")) - 1)
		if village_manager.deposit(entity.village_id, "food", 1 + bonus) > 0:
			_remove_entity(food_id)
			_award_job_xp(entity, "gatherer")
			return true
	return entity.position.distance_to(food.position) < 8.0

func _try_woodcut(entity: SimEntity, dt: float) -> bool:
	var tree_id := _find_nearest_tree(entity)
	if tree_id < 0:
		return false
	var tree: SimEntity = entities[tree_id]
	_move_toward(entity, tree.position, dt)
	if entity.position.distance_to(tree.position) < 4.0 and village_manager:
		var jobs := _jobs()
		var yield_amt: int = GameConfig.TREE_WOOD_YIELD
		if jobs:
			yield_amt = maxi(1, int(round(float(yield_amt) * _work_output_multiplier(entity, "gatherer"))))
		if village_manager.deposit(entity.village_id, "wood", yield_amt) > 0:
			_remove_entity(tree_id)
			_award_job_xp(entity, "gatherer")
			return true
	return entity.position.distance_to(tree.position) < 8.0

func _do_collect_work(entity: SimEntity, dt: float) -> void:
	_try_collect_food(entity, dt)

func _do_woodcut_work(entity: SimEntity, dt: float) -> void:
	if not _try_woodcut(entity, dt):
		_ai_wander_only(entity, dt)

func _do_builder_work(entity: SimEntity, dt: float) -> void:
	var site: SimEntity = _find_nearest_incomplete_building(entity.village_id, entity.position)
	if site == null:
		_ai_wander_only(entity, dt)
		return
	_move_toward(entity, site.position, dt)
	if entity.position.distance_to(site.position) < 8.0:
		var jobs := _jobs()
		var mult: float = _work_output_multiplier(entity, "builder")
		site.build_progress += dt * 2.5 * mult
		if site.build_progress >= site.build_time:
			site.build_progress = site.build_time
		if sim_tick_count % 10 == 0:
			_award_job_xp(entity, "builder")

func _do_blacksmith_work(entity: SimEntity, dt: float) -> void:
	if village_manager == null:
		return
	var village: VillageManager.Village = village_manager.get_village(entity.village_id)
	if village == null:
		return
	_move_toward(entity, village.center, dt)
	if entity.position.distance_to(village.center) > 6.0:
		return
	if int(village.stockpile.get("wood", 0)) < 1:
		return
	if sim_tick_count % 20 != 0:
		return
	if village_manager.withdraw(entity.village_id, "wood", 1) > 0:
		village.tech_points += 1
		_award_job_xp(entity, "blacksmith")

func _do_mine_work(entity: SimEntity, dt: float) -> void:
	var target := _find_mining_spot(entity)
	if target == Vector2.INF:
		_ai_wander_only(entity, dt)
		return
	_move_toward(entity, target, dt)
	if entity.position.distance_to(target) < 4.0 and village_manager and entity.village_id >= 0:
		var jobs := _jobs()
		var yield_amt: int = 1
		if jobs:
			yield_amt = maxi(1, int(round(float(yield_amt) * _work_output_multiplier(entity, "miner"))))
		if village_manager.deposit(entity.village_id, "wood", yield_amt) > 0:
			_award_job_xp(entity, "miner")

func _find_mining_spot(entity: SimEntity) -> Vector2:
	if world_manager == null:
		return Vector2.INF
	var best: Vector2 = Vector2.INF
	var best_dist := INF
	var ex := int(entity.position.x)
	var ey := int(entity.position.y)
	for dy in range(-16, 17):
		for dx in range(-16, 17):
			var wx := ex + dx
			var wy := ey + dy
			var tile: WorldTile = world_manager.get_world_data().get_tile(wx, wy)
			if tile == null:
				continue
			if tile.elevation < 0.55:
				continue
			if not is_position_walkable(wx, wy):
				continue
			var dist := entity.position.distance_to(Vector2(wx, wy))
			if dist < best_dist:
				best_dist = dist
				best = Vector2(wx, wy)
	return best

func _do_worker_work(entity: SimEntity, dt: float) -> void:
	if village_manager == null:
		return
	var village: VillageManager.Village = village_manager.get_village(entity.village_id)
	if village == null:
		return
	var food: int = int(village.stockpile.get("food", 0))
	var wood: int = int(village.stockpile.get("wood", 0))
	if _find_nearest_incomplete_building(entity.village_id, entity.position) != null and wood >= 1:
		_do_builder_work(entity, dt)
	elif food < 6:
		_do_gather_work(entity, dt)
	elif wood < 6:
		if not _try_woodcut(entity, dt):
			_do_patrol_work(entity, dt)
	else:
		_do_patrol_work(entity, dt)

func _do_beggar_work(entity: SimEntity, dt: float) -> void:
	if village_manager == null:
		_ai_wander_only(entity, dt)
		return
	var civ := _civ()
	var social := _social()
	var nearest_center := Vector2.INF
	var nearest_dist := INF
	for vid in village_manager.villages:
		var village: VillageManager.Village = village_manager.get_village(vid)
		if village == null:
			continue
		if civ and not civ.can_enter_territory(entity.village_id, village, social, entity, _active_raids):
			continue
		var dist := entity.position.distance_to(village.center)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest_center = village.center
	if nearest_center == Vector2.INF:
		_ai_wander_only(entity, dt)
		return
	_move_toward(entity, nearest_center, dt)
	if nearest_dist < 8.0 and sim_tick_count % 30 == 0 and randf() < 0.35:
		for vid in village_manager.villages:
			var village: VillageManager.Village = village_manager.get_village(vid)
			if village == null:
				continue
			if civ and not civ.can_enter_territory(entity.village_id, village, social, entity, _active_raids):
				continue
			if entity.position.distance_to(village.center) > 10.0:
				continue
			if village_manager.withdraw(vid, "food", 1) > 0:
				entity.hunger = maxf(entity.hunger - 0.35, 0.0)
				_award_job_xp(entity, "beggar")
				break

func _do_criminal_work(entity: SimEntity, dt: float) -> void:
	if village_manager == null:
		return
	var target_vid: int = entity.village_id
	var village: VillageManager.Village = village_manager.get_village(target_vid)
	if village == null:
		return
	_move_toward(entity, village.center, dt)
	if entity.position.distance_to(village.center) > 8.0:
		return
	if sim_tick_count % 25 != 0:
		return
	var stolen: int = village_manager.withdraw(target_vid, "food", 1)
	if stolen > 0:
		entity.hunger = maxf(entity.hunger - 0.4, 0.0)
		_award_job_xp(entity, "criminal")

func _do_patrol_work(entity: SimEntity, dt: float) -> void:
	if village_manager == null:
		_ai_wander_only(entity, dt)
		return
	var village: VillageManager.Village = village_manager.get_village(entity.village_id)
	if village == null:
		_ai_wander_only(entity, dt)
		return
	if not entity.has_target or entity.position.distance_to(entity.target_position) < 2.0:
		entity.target_position = village.center + Vector2(randf_range(-10, 10), randf_range(-10, 10))
		entity.has_target = true
	_move_toward(entity, entity.target_position, dt)

func _try_kidnap_prisoner(attacker_id: int, defender_id: int) -> void:
	if village_manager == null:
		return
	var defender: VillageManager.Village = village_manager.get_village(defender_id)
	if defender == null:
		return
	var attacker: VillageManager.Village = village_manager.get_village(attacker_id)
	var civ := _civ()
	var pool: Array = []
	for member_id in defender.member_ids:
		if not entities.has(member_id):
			continue
		var victim: SimEntity = entities[member_id]
		if victim.is_human() and victim.alive and victim.job != "raider" and not victim.is_slave:
			var life := _life()
			if life and life.is_child(victim):
				continue
			pool.append(victim)
	if pool.is_empty():
		return
	var captured: SimEntity = pool[randi() % pool.size()]
	if civ and attacker and civ.allows_slavery(attacker):
		_enslave_entity(captured, attacker_id, defender_id)
		return
	village_manager.remove_member(defender_id, captured.id)
	village_manager.add_member(attacker_id, captured.id)
	captured.job = ""
	captured.raid_target_village_id = -1
	var chronicle := get_node_or_null("/root/ChronicleManager")
	if chronicle and attacker:
		chronicle.log_custom("%s captured %s from %s." % [attacker.name, captured.display_name, defender.name])

func _find_capturable_intruder(owner_village_id: int, from_pos: Vector2) -> SimEntity:
	if village_manager == null:
		return null
	var owner: VillageManager.Village = village_manager.get_village(owner_village_id)
	if owner == null:
		return null
	var social := _social()
	var civ := _civ()
	var radius: float = float(social.config.get("guard_capture_radius", 18.0)) if social else 18.0
	var best: SimEntity = null
	var best_dist := radius
	for id in entities:
		var entity: SimEntity = entities[id]
		if not _is_capturable_intruder(entity, owner, civ, social):
			continue
		var dist := from_pos.distance_to(entity.position)
		if dist < best_dist:
			best_dist = dist
			best = entity
	return best

func _is_capturable_intruder(
	entity: SimEntity,
	owner: VillageManager.Village,
	civ: Node,
	social: Node
) -> bool:
	if entity == null or not entity.is_human() or not entity.alive:
		return false
	if entity.is_slave or entity.village_id < 0:
		return false
	if entity.village_id == owner.id:
		return false
	if not owner.contains_point(entity.position):
		return false
	if civ == null or not civ.has_closed_borders(owner) or not civ.allows_slavery(owner):
		return false
	if civ.can_enter_territory(entity.village_id, owner, social, entity, _active_raids):
		return false
	var life := _life()
	if life and life.is_child(entity):
		return false
	return true

func _guard_near_position(owner_village_id: int, pos: Vector2) -> bool:
	var social := _social()
	var radius: float = float(social.config.get("guard_capture_radius", 18.0)) if social else 18.0
	for id in entities:
		var guard: SimEntity = entities[id]
		if not guard.is_human() or not guard.alive or guard.village_id != owner_village_id:
			continue
		if guard.job not in ["soldier", "leader"]:
			continue
		if guard.position.distance_to(pos) <= radius:
			return true
	return false

func _try_capture_intruder(owner_village_id: int, intruder: SimEntity, forced_by_guard: bool = false) -> bool:
	if village_manager == null or intruder == null:
		return false
	var owner: VillageManager.Village = village_manager.get_village(owner_village_id)
	var civ := _civ()
	var social := _social()
	if owner == null or civ == null or not _is_capturable_intruder(intruder, owner, civ, social):
		return false
	if _enslave_attempt_cooldowns.has(intruder.id):
		var cooldown: int = int(social.config.get("enslavement_cooldown_ticks", 80)) if social else 80
		if sim_tick_count - int(_enslave_attempt_cooldowns[intruder.id]) < cooldown:
			return false
	_enslave_attempt_cooldowns[intruder.id] = sim_tick_count
	var capture_chance: float = 1.0 if forced_by_guard else float(social.config.get("intruder_capture_chance", 0.22))
	if not forced_by_guard and not _guard_near_position(owner_village_id, intruder.position):
		capture_chance *= 0.35
	if randf() > capture_chance:
		return false
	return _enslave_entity(intruder, owner_village_id, intruder.village_id)

func _enslave_entity(entity: SimEntity, owner_village_id: int, origin_village_id: int) -> bool:
	if entity == null or village_manager == null or entity.is_slave:
		return false
	var owner: VillageManager.Village = village_manager.get_village(owner_village_id)
	var civ := _civ()
	if owner == null or civ == null or not civ.allows_slavery(owner):
		return false
	var old_village_id: int = entity.village_id
	if old_village_id >= 0:
		village_manager.remove_member(old_village_id, entity.id)
	village_manager.add_member(owner_village_id, entity.id)
	entity.village_id = owner_village_id
	entity.is_slave = true
	entity.slave_origin_village_id = origin_village_id
	entity.raid_target_village_id = -1
	entity.travel_target_village_id = -1
	entity.job = civ.pick_slave_job(owner)
	var social := _social()
	if social and origin_village_id >= 0:
		social.on_enslavement(origin_village_id, owner_village_id, sim_tick_count)
	var chronicle := get_node_or_null("/root/ChronicleManager")
	if chronicle:
		var origin_name: String = "the wilds"
		if origin_village_id >= 0:
			var origin: VillageManager.Village = village_manager.get_village(origin_village_id)
			if origin:
				origin_name = origin.name
		chronicle.log_custom("%s enslaved %s from %s." % [owner.name, entity.display_name, origin_name])
	return true

func _balance_village_jobs() -> void:
	var jobs := _jobs()
	if jobs and jobs.has_method("balance_village_jobs") and village_manager:
		jobs.balance_village_jobs(village_manager, entities)

func spawn_entity(type_name: String, pos: Vector2) -> SimEntity:
	if entities.size() >= GameConfig.entity_cap:
		return null
	if not spawn_defs.has(type_name):
		return null

	var def: Dictionary = spawn_defs[type_name]
	var entity := SimEntity.new(next_id)
	next_id += 1
	_apply_spawn_def(entity, def, type_name)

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
	_spatial_grid.insert(entity.id, entity.position)
	if entity.is_human():
		_human_count += 1
	_needs_redraw = true
	EventBus.entity_spawned.emit(entity.id)

	if entity.is_human():
		var chronicle := get_node_or_null("/root/ChronicleManager")
		if chronicle:
			chronicle.log_birth(entity.display_name, pos)
		var audio := get_node_or_null("/root/AudioManager")
		if audio and audio.has_method("play_event"):
			audio.play_event("birth")
		var life := _life()
		if life:
			life.on_human_spawned(entity)

	return entity

func spawn_child(pos: Vector2, parent_a: SimEntity, parent_b: SimEntity) -> SimEntity:
	var child := spawn_entity("HUMAN", pos)
	if child == null or parent_a == null or parent_b == null:
		return child
	var life := _life()
	if life:
		life.configure_child(child, parent_a, parent_b, entities)
	if village_manager and parent_a.village_id >= 0:
		village_manager.add_member(parent_a.village_id, child.id)
	return child

func _apply_spawn_def(entity: SimEntity, def: Dictionary, type_name: String) -> void:
	var category: String = str(def.get("category", ""))
	entity.subtype = str(def.get("subtype", ""))
	match category:
		"human":
			entity.entity_type = SimEntity.EntityType.HUMAN
			entity.display_name = NameGenerator.generate_name()
		"animal":
			entity.entity_type = SimEntity.EntityType.ANIMAL
			entity.display_name = def.get("name", type_name.capitalize())
		"boat":
			entity.entity_type = SimEntity.EntityType.ANIMAL
			entity.subtype = str(def.get("subtype", "fishing_boat"))
			entity.display_name = def.get("name", "Boat")
		"horse":
			entity.entity_type = SimEntity.EntityType.ANIMAL
			entity.subtype = str(def.get("subtype", "horse"))
			entity.display_name = def.get("name", "Horse")
		"cart":
			entity.entity_type = SimEntity.EntityType.ANIMAL
			entity.subtype = str(def.get("subtype", "horse_cart"))
			entity.display_name = def.get("name", "Cart")
		"food":
			entity.entity_type = SimEntity.EntityType.FOOD
			entity.display_name = def.get("name", "Food")
		"crop":
			entity.entity_type = SimEntity.EntityType.CROP
			entity.display_name = def.get("name", "Crop")
			entity.growth_time = float(def.get("growth_time", 15.0))
			entity.growth_progress = 0.0
			entity.crop_yield = int(def.get("crop_yield", 1))
		"tree":
			entity.entity_type = SimEntity.EntityType.TREE
			entity.display_name = def.get("name", "Tree")
		"item":
			entity.entity_type = SimEntity.EntityType.ITEM
			entity.display_name = def.get("name", "Item")
		_:
			match type_name:
				"HUMAN":
					entity.entity_type = SimEntity.EntityType.HUMAN
					entity.display_name = NameGenerator.generate_name()
				"ANIMAL", "DEER", "BOAR", "SHEEP", "COW", "DOG":
					entity.entity_type = SimEntity.EntityType.ANIMAL
					entity.display_name = def.get("name", type_name.capitalize())
				"HORSE":
					entity.entity_type = SimEntity.EntityType.ANIMAL
					entity.subtype = "horse"
					entity.display_name = def.get("name", "Horse")
				"FOOD":
					entity.entity_type = SimEntity.EntityType.FOOD
				"TREE":
					entity.entity_type = SimEntity.EntityType.TREE
				"ITEM":
					entity.entity_type = SimEntity.EntityType.ITEM
				_:
					if type_name.ends_with("_SEED"):
						entity.entity_type = SimEntity.EntityType.CROP
						entity.display_name = def.get("name", "Crop")
						entity.growth_time = float(def.get("growth_time", 15.0))
						entity.crop_yield = int(def.get("crop_yield", 1))

func spawn_building(building_id: String, pos: Vector2, village_id: int = -1) -> SimEntity:
	if not building_defs.has(building_id):
		return null
	if not can_place_building_type(building_id, pos):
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
	entity.production_unit = str(def.get("produces_unit", ""))
	entity.production_time = float(def.get("unit_build_time", 0.0))
	entity.village_id = village_id
	entity.completed = false
	entity.build_progress = 0.0
	entities[entity.id] = entity
	_spatial_grid.insert(entity.id, entity.position)
	_needs_redraw = true
	var wx := int(pos.x)
	var wy := int(pos.y)
	EventBus.building_placed.emit(building_id, wx, wy)
	EventBus.entity_spawned.emit(entity.id)
	return entity

func is_village_hq_building(building_id: String) -> bool:
	if not building_defs.has(building_id):
		return false
	return bool(building_defs[building_id].get("is_village_hq", false))

func spawn_village_hq(pos: Vector2, village_id: int) -> SimEntity:
	var entity := spawn_building("village_hq", pos, village_id)
	if entity == null:
		return null
	entity.completed = true
	entity.build_progress = entity.build_time
	var wx := int(pos.x)
	var wy := int(pos.y)
	EventBus.building_completed.emit(entity.building_type, wx, wy)
	return entity

func kill_entity(entity: SimEntity, cause: String) -> void:
	_kill_entity(entity, cause)

func remove_entity(id: int) -> void:
	if not entities.has(id):
		return
	var entity: SimEntity = entities[id]
	if entity.is_human() and entity.alive:
		_human_count = maxi(0, _human_count - 1)
	if entity.is_building():
		for occupant_id in entity.occupants:
			if entities.has(occupant_id):
				entities[occupant_id].home_building_id = -1
		if entity.village_id >= 0 and village_manager:
			village_manager.remove_building(entity.village_id, id)
	_remove_entity(id)

func _kill_entity(entity: SimEntity, cause: String) -> void:
	entity.alive = false
	if not entity.is_building():
		_spatial_grid.remove(entity.id)
	if entity.is_human():
		_human_count = maxi(0, _human_count - 1)
	_needs_redraw = true
	if entity.home_building_id >= 0 and entities.has(entity.home_building_id):
		var home: SimEntity = entities[entity.home_building_id]
		home.occupants.erase(entity.id)
	if entity.village_id >= 0 and village_manager:
		village_manager.remove_member(entity.village_id, entity.id)
		village_manager.on_leader_died(entity.village_id, entity.id)
	if entity.is_human():
		var chronicle := get_node_or_null("/root/ChronicleManager")
		if chronicle:
			chronicle.log_death(entity.display_name, cause)
		var audio := get_node_or_null("/root/AudioManager")
		if audio and audio.has_method("play_event"):
			audio.play_event("death")
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.entity_died.emit(entity.id)

func _cleanup_dead_entities() -> void:
	var to_remove: Array = []
	for id in entities:
		var entity: SimEntity = entities[id]
		if not entity.alive and not entity.is_building():
			to_remove.append(id)
	for id in to_remove:
		_remove_entity(id)

func _remove_entity(id: int) -> void:
	if entities.has(id):
		_spatial_grid.remove(id)
		entities.erase(id)
		_needs_redraw = true

func get_entity_at(pos: Vector2, radius: float = 8.0) -> SimEntity:
	var best_id := _spatial_grid.query_nearest_id(
		pos,
		entities,
		radius,
		func(entity: SimEntity) -> bool: return entity.alive or entity.is_building()
	)
	if best_id < 0:
		return null
	return entities[best_id]

func get_human_count() -> int:
	return _human_count

func _recount_humans() -> void:
	_human_count = 0
	for id in entities:
		var entity: SimEntity = entities[id]
		if entity.is_human() and entity.alive:
			_human_count += 1

func get_entities() -> Dictionary:
	return entities

func set_paused(p: bool) -> void:
	paused = p
	_needs_redraw = true

func set_sim_speed_index(index: int) -> void:
	sim_speed_index = clampi(index, 0, GameConfig.sim_speeds.size() - 1)
	sim_speed = GameConfig.sim_speeds[sim_speed_index]
	EventBus.sim_speed_changed.emit(sim_speed)

func _on_sim_paused(p: bool) -> void:
	paused = p

func _on_sim_speed_changed(speed: float) -> void:
	sim_speed = speed

func _draw() -> void:
	var visible := _get_visible_tile_rect()
	if GameConfig.draw_territory_arcs and village_manager:
		for vid in village_manager.villages:
			var village: VillageManager.Village = village_manager.get_village(vid)
			if village == null:
				continue
			if not visible.has_point(village.center):
				continue
			var center_px := (village.center * GameConfig.TILE_SIZE + Vector2(GameConfig.TILE_SIZE / 2.0, GameConfig.TILE_SIZE / 2.0)).floor()
			var radius_px: float = village.territory_radius * GameConfig.TILE_SIZE
			var fill_color := Color(village.color.r, village.color.g, village.color.b, 0.14)
			var border_color := Color(village.color.r, village.color.g, village.color.b, 0.58)
			draw_circle(center_px, radius_px, fill_color)
			draw_arc(center_px, radius_px, 0, TAU, 64, border_color, 1.5, true)
	for id in entities:
		var entity: SimEntity = entities[id]
		if not entity.alive and not entity.is_building() and not entity.is_crop():
			continue
		if not visible.has_point(entity.position):
			continue
		var draw_pos := (entity.position * GameConfig.TILE_SIZE + Vector2(GameConfig.TILE_SIZE / 2.0, GameConfig.TILE_SIZE / 2.0)).floor()
		var shirt_color := Color.TRANSPARENT
		if entity.village_id >= 0 and village_manager:
			var v: VillageManager.Village = village_manager.get_village(entity.village_id)
			if v:
				shirt_color = v.color
		EntityArt.draw_entity(self, entity, draw_pos, shirt_color)
		if GameConfig.draw_need_bars and entity.is_human() and entity.alive:
			EntityArt.draw_need_bars(self, draw_pos, entity)

func _get_camera_center_tiles() -> Vector2:
	if game_camera == null:
		return Vector2(GameConfig.WORLD_WIDTH / 2.0, GameConfig.WORLD_HEIGHT / 2.0)
	return game_camera.get_screen_center_position() / GameConfig.TILE_SIZE

func _get_visible_tile_rect() -> Rect2:
	if game_camera == null:
		return Rect2(-GameConfig.draw_cull_margin_tiles, -GameConfig.draw_cull_margin_tiles,
			GameConfig.WORLD_WIDTH + GameConfig.draw_cull_margin_tiles * 2.0,
			GameConfig.WORLD_HEIGHT + GameConfig.draw_cull_margin_tiles * 2.0)
	var vp_size := get_viewport().get_visible_rect().size
	var zoom := game_camera.zoom.x
	var half := (vp_size / zoom) / (2.0 * GameConfig.TILE_SIZE)
	var center := _get_camera_center_tiles()
	var margin := GameConfig.draw_cull_margin_tiles
	return Rect2(center - half - Vector2(margin, margin), half * 2.0 + Vector2(margin * 2.0, margin * 2.0))

func serialize() -> Dictionary:
	var entity_list: Array = []
	for id in entities:
		entity_list.append(entities[id].to_dict())
	return {
		"next_id": next_id,
		"entities": entity_list,
		"sim_tick_count": sim_tick_count,
		"farm_cooldowns": farm_cooldowns,
		"active_raids": _active_raids.duplicate(),
	}

func deserialize(data: Dictionary) -> void:
	entities.clear()
	farm_cooldowns.clear()
	_spatial_grid.clear()
	_human_count = 0
	next_id = data.get("next_id", 0)
	sim_tick_count = data.get("sim_tick_count", 0)
	var raw_cooldowns: Dictionary = data.get("farm_cooldowns", {})
	for key in raw_cooldowns:
		var val: int = int(raw_cooldowns[key])
		# Legacy wall-clock values are far larger than sim ticks — treat as ready.
		if val > sim_tick_count + 10000:
			continue
		farm_cooldowns[int(key)] = val
	for entry in data.get("entities", []):
		var entity := SimEntity.new()
		entity.from_dict(entry)
		entities[entity.id] = entity
		_spatial_grid.insert(entity.id, entity.position)
		next_id = maxi(next_id, entity.id + 1)
	_recount_humans()
	_needs_redraw = true
	_restore_active_raids(data.get("active_raids", {}))

func _restore_active_raids(saved: Dictionary) -> void:
	_active_raids.clear()
	if saved is Dictionary and not saved.is_empty():
		for key in saved:
			_active_raids[int(key)] = int(saved[key])
		return
	# Rebuild from raider jobs when loading older saves.
	for id in entities:
		var entity: SimEntity = entities[id]
		if entity.job == "raider" and entity.village_id >= 0 and entity.raid_target_village_id >= 0:
			_active_raids[entity.village_id] = entity.raid_target_village_id
