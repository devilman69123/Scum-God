class_name SimEntity
extends RefCounted

enum EntityType { HUMAN, ANIMAL, FOOD, TREE, ITEM, BUILDING, CROP }

var id: int = -1
var entity_type: EntityType = EntityType.HUMAN
var subtype: String = ""
var display_name: String = ""
var position: Vector2 = Vector2.ZERO
var health: float = 100.0
var max_health: float = 100.0
var hunger: float = 0.0
var thirst: float = 0.0
var warmth: float = 1.0
var alive: bool = true
var color: Color = Color.WHITE
var size: float = 6.0
var speed: float = 40.0

# AI state
var target_position: Vector2 = Vector2.ZERO
var has_target: bool = false
var job: String = ""
var job_xp: Dictionary = {}
var village_id: int = -1
var home_building_id: int = -1
var raid_target_village_id: int = -1
var dynasty_id: int = -1
var birth_year: int = -1
var parent_ids: Array = []
var children_ids: Array = []
var apprentice_parent_id: int = -1
var apprentice_job: String = ""
var adult_transitioned: bool = false
var is_slave: bool = false
var slave_origin_village_id: int = -1

# Building-specific
var building_type: String = ""
var build_progress: float = 0.0
var build_time: float = 0.0
var completed: bool = false
var warmth_bonus: float = 0.0
var shelter_capacity: int = 0
var food_output: float = 0.0
var storage_capacity: int = 0
var production_progress: float = 0.0
var production_time: float = 0.0
var production_unit: String = ""
var occupants: Array = []
var mount_trained: bool = false
var travel_target_village_id: int = -1
var uses_cart: bool = false

# Rates from spawn table
var hunger_rate: float = 0.02
var thirst_rate: float = 0.03
var warmth_decay: float = 0.015
var nutrition: float = 0.0
var hydration: float = 0.0
var growth_progress: float = 0.0
var growth_time: float = 0.0
var crop_yield: int = 1

func _init(eid: int = -1) -> void:
	id = eid

func is_human() -> bool:
	return entity_type == EntityType.HUMAN

func is_building() -> bool:
	return entity_type == EntityType.BUILDING

func is_consumable() -> bool:
	return entity_type == EntityType.FOOD or (entity_type == EntityType.CROP and growth_progress >= 1.0)

func is_crop() -> bool:
	return entity_type == EntityType.CROP

func is_crop_mature() -> bool:
	return entity_type == EntityType.CROP and growth_progress >= 1.0

func is_mobile() -> bool:
	return entity_type in [EntityType.HUMAN, EntityType.ANIMAL]

func is_boat() -> bool:
	return entity_type == EntityType.ANIMAL and subtype == "fishing_boat"

func is_horse() -> bool:
	return entity_type == EntityType.ANIMAL and subtype == "horse"

func is_dog() -> bool:
	return entity_type == EntityType.ANIMAL and subtype == "dog"

func is_domestic_animal() -> bool:
	return is_horse() or is_dog() or is_cart() or is_boat()

func is_cart() -> bool:
	return entity_type == EntityType.ANIMAL and subtype == "horse_cart"

func get_world_pos() -> Vector2i:
	return Vector2i(int(position.x), int(position.y))

func summarize(village_manager: Node = null) -> String:
	var lines: Array = []
	if display_name != "":
		lines.append(display_name)
	else:
		lines.append(EntityType.keys()[entity_type])
	lines.append("Pos: (%d, %d)" % [int(position.x), int(position.y)])
	if is_mobile():
		lines.append("Health: %.0f/%.0f" % [health, max_health])
		lines.append("Hunger: %.0f%%" % (hunger * 100))
		lines.append("Thirst: %.0f%%" % (thirst * 100))
		lines.append("Warmth: %.0f%%" % (warmth * 100))
		if subtype != "":
			lines.append("Species: %s" % subtype.capitalize())
		if job != "":
			var job_label: String = job.capitalize()
			if is_slave:
				job_label = "Slave (%s)" % job_label
			var xp: int = int(job_xp.get(job, 0))
			var level: int = mini(10, xp / 10)
			if level > 0:
				lines.append("Job: %s Lv.%d" % [job_label, level])
			else:
				lines.append("Job: %s" % job_label)
		if is_human() and birth_year >= 0:
			var life := Engine.get_main_loop()
			if life is SceneTree:
				var life_mgr = life.root.get_node_or_null("LifeManager")
				if life_mgr and life_mgr.has_method("summarize_family"):
					var family_text: String = life_mgr.summarize_family(self, {})
					if family_text != "":
						lines.append(family_text)
		if village_id >= 0:
			if village_manager and village_manager.has_method("get_village"):
				var village = village_manager.get_village(village_id)
				if village:
					lines.append("Village: %s" % village.name)
					if village_manager.has_method("get_leader_name"):
						var leader_name: String = village_manager.get_leader_name(village_id)
						if leader_name != "":
							lines.append("Leader: %s" % leader_name)
				else:
					lines.append("Village: %d" % village_id)
			else:
				lines.append("Village: %d" % village_id)
		if job == "raider" and raid_target_village_id >= 0 and village_manager:
			var target = village_manager.get_village(raid_target_village_id)
			if target:
				lines.append("Raiding: %s" % target.name)
	elif is_crop():
		var stage := "Mature" if growth_progress >= 1.0 else "Growing"
		lines.append("Crop: %s" % (subtype.capitalize() if subtype != "" else "Seed"))
		lines.append("Stage: %s (%.0f%%)" % [stage, clampf(growth_progress, 0.0, 1.0) * 100])
	if is_building():
		lines.append("Building: %s" % building_type)
		if not completed:
			var denom: float = maxf(build_time, 0.001)
			lines.append("Progress: %.0f%%" % (build_progress / denom * 100))
		else:
			lines.append("Status: Complete")
	return "\n".join(lines)

func to_dict() -> Dictionary:
	return {
		"id": id,
		"entity_type": entity_type,
		"display_name": display_name,
		"position": {"x": position.x, "y": position.y},
		"health": health,
		"max_health": max_health,
		"hunger": hunger,
		"thirst": thirst,
		"warmth": warmth,
		"alive": alive,
		"color": [color.r, color.g, color.b],
		"size": size,
		"speed": speed,
		"has_target": has_target,
		"target_position": {"x": target_position.x, "y": target_position.y},
		"job": job,
		"job_xp": job_xp,
		"village_id": village_id,
		"home_building_id": home_building_id,
		"raid_target_village_id": raid_target_village_id,
		"dynasty_id": dynasty_id,
		"birth_year": birth_year,
		"parent_ids": parent_ids,
		"children_ids": children_ids,
		"apprentice_parent_id": apprentice_parent_id,
		"apprentice_job": apprentice_job,
		"adult_transitioned": adult_transitioned,
		"is_slave": is_slave,
		"slave_origin_village_id": slave_origin_village_id,
		"production_progress": production_progress,
		"production_time": production_time,
		"production_unit": production_unit,
		"mount_trained": mount_trained,
		"travel_target_village_id": travel_target_village_id,
		"uses_cart": uses_cart,
		"building_type": building_type,
		"build_progress": build_progress,
		"build_time": build_time,
		"completed": completed,
		"warmth_bonus": warmth_bonus,
		"shelter_capacity": shelter_capacity,
		"food_output": food_output,
		"storage_capacity": storage_capacity,
		"occupants": occupants,
		"hunger_rate": hunger_rate,
		"thirst_rate": thirst_rate,
		"warmth_decay": warmth_decay,
		"nutrition": nutrition,
		"hydration": hydration,
		"subtype": subtype,
		"growth_progress": growth_progress,
		"growth_time": growth_time,
		"crop_yield": crop_yield,
	}

func from_dict(data: Dictionary) -> void:
	id = data.get("id", -1)
	entity_type = data.get("entity_type", EntityType.HUMAN)
	display_name = data.get("display_name", "")
	var pos: Dictionary = data.get("position", {})
	position = Vector2(pos.get("x", 0), pos.get("y", 0))
	health = data.get("health", 100.0)
	max_health = data.get("max_health", 100.0)
	hunger = data.get("hunger", 0.0)
	thirst = data.get("thirst", 0.0)
	warmth = data.get("warmth", 1.0)
	alive = data.get("alive", true)
	var c: Array = data.get("color", [1, 1, 1])
	color = Color(c[0], c[1], c[2])
	size = data.get("size", 6.0)
	speed = data.get("speed", 40.0)
	has_target = data.get("has_target", false)
	var tp: Dictionary = data.get("target_position", {})
	target_position = Vector2(tp.get("x", 0), tp.get("y", 0))
	job = data.get("job", "")
	if job == "collector" or job == "woodcutter":
		job = "gatherer"
	job_xp = data.get("job_xp", {})
	village_id = data.get("village_id", -1)
	home_building_id = data.get("home_building_id", -1)
	raid_target_village_id = data.get("raid_target_village_id", -1)
	dynasty_id = data.get("dynasty_id", -1)
	birth_year = data.get("birth_year", -1)
	parent_ids = data.get("parent_ids", [])
	children_ids = data.get("children_ids", [])
	apprentice_parent_id = data.get("apprentice_parent_id", -1)
	apprentice_job = data.get("apprentice_job", "")
	adult_transitioned = data.get("adult_transitioned", false)
	is_slave = data.get("is_slave", false)
	slave_origin_village_id = data.get("slave_origin_village_id", -1)
	production_progress = data.get("production_progress", 0.0)
	production_time = data.get("production_time", 0.0)
	production_unit = data.get("production_unit", "")
	mount_trained = data.get("mount_trained", false)
	travel_target_village_id = data.get("travel_target_village_id", -1)
	uses_cart = data.get("uses_cart", false)
	building_type = data.get("building_type", "")
	build_progress = data.get("build_progress", 0.0)
	build_time = data.get("build_time", 0.0)
	completed = data.get("completed", false)
	warmth_bonus = data.get("warmth_bonus", 0.0)
	shelter_capacity = data.get("shelter_capacity", 0)
	food_output = data.get("food_output", 0.0)
	storage_capacity = data.get("storage_capacity", 0)
	occupants = data.get("occupants", [])
	hunger_rate = data.get("hunger_rate", 0.02)
	thirst_rate = data.get("thirst_rate", 0.03)
	warmth_decay = data.get("warmth_decay", 0.015)
	nutrition = data.get("nutrition", 0.0)
	hydration = data.get("hydration", 0.0)
	subtype = data.get("subtype", "")
	growth_progress = data.get("growth_progress", 0.0)
	growth_time = data.get("growth_time", 0.0)
	crop_yield = data.get("crop_yield", 1)
