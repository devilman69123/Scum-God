extends Node

# World events
signal world_generated
signal tile_changed(world_x: int, world_y: int)
signal chunk_dirty(chunk_x: int, chunk_y: int, local_x: int, local_y: int)

# Entity events
signal entity_spawned(entity_id: int)
signal entity_died(entity_id: int)
signal entity_selected(entity_id: int)

# Simulation events
signal sim_tick(tick: int)
signal sim_paused(paused: bool)
signal sim_speed_changed(speed: float)

# Building events
signal building_placed(building_id: String, world_x: int, world_y: int)
signal building_completed(building_id: String, world_x: int, world_y: int)

# Chronicle events
signal chronicle_entry_added(year: int, text: String)

# UI events
signal tool_changed(tool_name: String)
signal tool_feedback(message: String)
signal inspect_tile(world_x: int, world_y: int)
signal inspect_entity(entity_id: int)
signal village_hq_clicked(village_id: int)
signal radial_menu_requested(screen_pos: Vector2)
signal raid_started(attacker_village_id: int, defender_village_id: int)
signal raid_resolved(attacker_village_id: int, defender_village_id: int, food_stolen: int)
signal relation_changed(village_a: int, village_b: int, value: float)
signal village_leader_changed(village_id: int, leader_id: int)
signal trade_completed(village_a: int, village_b: int)
signal tech_unlocked(village_id: int, tech_id: String)
signal skill_unlocked(village_id: int, skill_id: String)
signal village_automatic_changed(village_id: int, enabled: bool)
signal world_automatic_changed(enabled: bool)
signal era_advanced(village_id: int, era_id: String)
signal job_level_up(entity_id: int, job_id: String, level: int)
signal disaster_triggered(disaster_id: String, village_id: int)

# Save events
signal game_saved(slot: String)
signal game_loaded(slot: String)
