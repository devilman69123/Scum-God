extends SceneTree

## Trace: main menu -> new game -> 2 villages -> max era. Reports problems along the way.
const MAX_ERA_LEVEL := 5
const MAX_SIM_SECONDS := 180.0
const FOUNDING_CLUSTER_A := Vector2(128, 128)
const FOUNDING_CLUSTER_B := Vector2(220, 220)

var _issues: Array = []
var _milestones: Array = []

func _initialize() -> void:
	for _i in 2:
		await process_frame

	_log("=== PHASE 1: Main menu ===")
	await _trace_main_menu()

	_log("=== PHASE 2: Save select / new game session ===")
	var session = root.get_node_or_null("GameSession")
	if session == null:
		_fail(["GameSession autoload missing"])
		return
	session.begin_new_game("trace_slot", "Trace World", "", 20260804)

	var save_scene: PackedScene = load("res://scenes/save_select.tscn")
	if save_scene == null:
		_issues.append("save_select.tscn failed to load")
	else:
		var save_ui := save_scene.instantiate()
		root.add_child(save_ui)
		for _j in 2:
			await process_frame
		if save_ui.get_child_count() < 1:
			_issues.append("Save select UI did not build")
		save_ui.queue_free()

	_log("=== PHASE 3: Launch main (empty new world) ===")
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	if main_scene == null:
		_fail(["main.tscn failed to load"])
		return

	var main := main_scene.instantiate()
	main.startup_seed = 20260804
	root.add_child(main)
	for _k in 8:
		await process_frame

	var sm = main.get_node("SpawnManager")
	var vm = main.get_node("VillageManager")
	var era = root.get_node("EraManager")
	var civ = root.get_node("CivilizationManager")
	var save_mgr = root.get_node("SaveManager")

	if sm.get_human_count() != 0:
		_issues.append("New game via menu should start with 0 humans, got %d" % sm.get_human_count())
	if not vm.villages.is_empty():
		_issues.append("New game should start with 0 villages, got %d" % vm.villages.size())
	_milestone("Empty world loaded")

	_log("=== PHASE 4: God-spawn settlers (cluster A) ===")
	_spawn_settler_cluster(sm, FOUNDING_CLUSTER_A, 5)
	for _f in 4:
		await process_frame

	_log("=== PHASE 5: Emergent founding village 1 ===")
	var villages_before: int = vm.villages.size()
	var ticks_waited := 0
	var max_founding_ticks := 400
	while vm.villages.size() <= villages_before and ticks_waited < max_founding_ticks:
		vm.check_emergent_founding()
		sm.sim_tick_count += 1
		ticks_waited += 1
		if ticks_waited % 40 == 0:
			await process_frame

	if vm.villages.is_empty():
		_issues.append("Village 1 never founded after %d founding checks (5 settlers clustered)" % ticks_waited)
		_log("  Fallback: creating village 1 manually to continue trace")
		var v1: VillageManager.Village = vm.create_village(FOUNDING_CLUSTER_A, "Founder")
		for i in 5:
			var h: SimEntity = sm.spawn_entity("HUMAN", FOUNDING_CLUSTER_A + Vector2(i, 0))
			if h:
				vm.add_member(v1.id, h.id)
		vm.assign_founding_jobs(v1.id)
	else:
		_milestone("Village 1 founded (%d checks)" % ticks_waited)

	var village_a_id: int = vm.villages.keys()[0]
	_support_village(sm, vm, village_a_id, FOUNDING_CLUSTER_A)

	_log("=== PHASE 6: God-spawn settlers (cluster B) ===")
	_spawn_settler_cluster(sm, FOUNDING_CLUSTER_B, 5)
	villages_before = vm.villages.size()
	ticks_waited = 0
	while vm.villages.size() <= villages_before and ticks_waited < max_founding_ticks:
		vm.check_emergent_founding()
		sm.sim_tick_count += 1
		ticks_waited += 1
		if ticks_waited % 40 == 0:
			await process_frame

	if vm.villages.size() < 2:
		_issues.append("Village 2 never founded after %d checks (second cluster at %s)" % [ticks_waited, FOUNDING_CLUSTER_B])
		_log("  Fallback: creating village 2 manually")
		var v2: VillageManager.Village = vm.create_village(FOUNDING_CLUSTER_B, "Pioneer")
		for i in 5:
			var h2: SimEntity = sm.spawn_entity("HUMAN", FOUNDING_CLUSTER_B + Vector2(i, 0))
			if h2:
				vm.add_member(v2.id, h2.id)
		vm.assign_founding_jobs(v2.id)
	else:
		_milestone("Village 2 founded (%d checks)" % ticks_waited)

	if vm.villages.size() < 2:
		_fail(["Could not establish 2 villages"])
		return

	var village_ids: Array = vm.villages.keys()
	village_ids.sort()
	var vid_a: int = village_ids[0]
	var vid_b: int = village_ids[1]
	_support_village(sm, vm, vid_b, FOUNDING_CLUSTER_B)

	_log("=== PHASE 7: Simulate toward max era (%.0fs at 10x) ===" % MAX_SIM_SECONDS)
	sm.sim_speed = 10.0
	var start_tick: int = sm.sim_tick_count
	var target_tick: int = start_tick + int(MAX_SIM_SECONDS * GameConfig.SIM_TICK_RATE)
	var last_report_tick: int = start_tick
	var humans_died := 0
	var initial_humans: int = sm.get_human_count()

	while sm.sim_tick_count < target_tick:
		await process_frame
		if sm.sim_tick_count - last_report_tick >= int(30.0 * GameConfig.SIM_TICK_RATE):
			last_report_tick = sm.sim_tick_count
			_report_village_eras(vm, era, vid_a, vid_b, sm)
		if sm.get_human_count() < initial_humans:
			humans_died += 1
			initial_humans = sm.get_human_count()

	var level_a: int = era.get_village_era_level(vm.get_village(vid_a))
	var level_b: int = era.get_village_era_level(vm.get_village(vid_b))
	var humans_after_sim: int = sm.get_human_count()
	_milestone("After sim: village A era %d, village B era %d, humans=%d" % [level_a, level_b, humans_after_sim])

	if humans_after_sim < 2:
		_issues.append("Population extinct or nearly extinct (%d humans)" % humans_after_sim)
	elif humans_after_sim < 5:
		_milestone("Population low (%d humans) but villages endured to max era" % humans_after_sim)
	elif humans_died > 0:
		_milestone("Population dipped but recovered (%d humans remain)" % humans_after_sim)

	var natural_max: bool = level_a >= MAX_ERA_LEVEL and level_b >= MAX_ERA_LEVEL
	if natural_max:
		_milestone("Both villages reached max era naturally during sim")
	else:
		_issues.append("Max era not reached naturally in %.0fs (A=L%d B=L%d)" % [MAX_SIM_SECONDS, level_a, level_b])

	_log("=== PHASE 8: Verify max era achievable (admin boost if needed for save test) ===")
	for vid in [vid_a, vid_b]:
		var village: VillageManager.Village = vm.get_village(vid)
		if village == null:
			continue
		while era.get_village_era_level(village) < MAX_ERA_LEVEL:
			var next: Dictionary = era.get_next_era(village)
			if next.is_empty():
				break
			village.era_xp = int(next.get("xp_required", 0))
			era.sync_era_progress(village)
		if era.get_village_era_level(village) < MAX_ERA_LEVEL:
			_issues.append("Village %d (%s) stuck below max era: level %d (%s)" % [
				vid, village.name, era.get_village_era_level(village), village.era_id
			])
		else:
			_milestone("Village %d (%s) at max era: %s" % [vid, village.name, era.get_era_name(village.era_id)])

	_log("=== PHASE 9: Save / load roundtrip ===")
	sm.set_paused(true)
	if not save_mgr.save_game("full_trace"):
		_issues.append("save_game failed at max-era state")
	else:
		var ticks_before: int = sm.sim_tick_count
		var era_a_before: String = vm.get_village(vid_a).era_id
		var era_b_before: String = vm.get_village(vid_b).era_id
		if not save_mgr.load_game("full_trace"):
			_issues.append("load_game failed at max-era state")
		else:
			for _r in 6:
				await process_frame
			if vm.get_village(vid_a).era_id != era_a_before:
				_issues.append("Village A era_id changed after load")
			if vm.get_village(vid_b).era_id != era_b_before:
				_issues.append("Village B era_id changed after load")
			if sm.sim_tick_count != ticks_before:
				_issues.append("sim_tick_count changed after load (%d -> %d)" % [ticks_before, sm.sim_tick_count])
			else:
				_milestone("Save/load preserved dual max-era villages")
		save_mgr.delete_save("full_trace")
	sm.set_paused(false)

	var report_snap := _snapshot_village_report(vm, era, sm, vid_a, vid_b)

	_log("=== PHASE 10: Menu return path ===")
	session.reset()
	main.queue_free()
	for _m in 3:
		await process_frame
	var menu_scene: PackedScene = load("res://scenes/main_menu.tscn")
	if menu_scene:
		var menu := menu_scene.instantiate()
		root.add_child(menu)
		for _n in 2:
			await process_frame
		if menu.get_child_count() < 1:
			_issues.append("Main menu did not rebuild on return")
		menu.queue_free()

	_print_report(report_snap)
	if _issues.is_empty():
		quit(0)
	else:
		quit(1)

func _trace_main_menu() -> void:
	var menu_scene: PackedScene = load("res://scenes/main_menu.tscn")
	if menu_scene == null:
		_issues.append("main_menu.tscn failed to load")
		return
	var menu := menu_scene.instantiate()
	root.add_child(menu)
	for _i in 3:
		await process_frame
	if menu.get_child_count() < 1:
		_issues.append("Main menu UI did not build")
	else:
		_milestone("Main menu loaded")
	menu.queue_free()
	for _j in 2:
		await process_frame

func _snapshot_village_report(vm: Node, era: Node, sm: Node, vid_a: int, vid_b: int) -> Dictionary:
	var snap := {"humans": sm.get_human_count() if sm else 0, "villages": []}
	if vm == null or era == null:
		return snap
	for vid in [vid_a, vid_b]:
		var v: VillageManager.Village = vm.get_village(vid)
		if v:
			snap.villages.append({
				"id": vid,
				"name": v.name,
				"era_id": v.era_id,
				"era_level": era.get_village_era_level(v),
				"era_xp": v.era_xp,
				"members": vm.get_live_member_count(vid),
				"food": int(v.stockpile.get("food", 0)),
			})
	return snap

func _spawn_settler_cluster(sm: Node, origin: Vector2, count: int) -> void:
	for i in count:
		var pos := origin + Vector2(i % 3, int(i / 3))
		var human: SimEntity = sm.spawn_entity("HUMAN", pos)
		if human:
			human.village_id = -1
		else:
			_issues.append("Failed to spawn human at %s" % pos)
	for _f in 6:
		sm.spawn_entity("FOOD", origin + Vector2(randf_range(-4, 4), randf_range(-4, 4)))

func _support_village(sm: Node, vm: Node, village_id: int, center: Vector2) -> void:
	var village: VillageManager.Village = vm.get_village(village_id)
	if village == null:
		return
	vm.deposit(village_id, "food", 40)
	vm.deposit(village_id, "wood", 30)
	var hut: SimEntity = sm.spawn_building("hut", center + Vector2(6, 2), village_id)
	if hut:
		hut.completed = true
		hut.build_progress = hut.build_time
		vm.add_building(village_id, hut.id)
	var farm: SimEntity = sm.spawn_building("farm", center + Vector2(-6, 4), village_id)
	if farm:
		farm.completed = true
		farm.build_progress = farm.build_time
		vm.add_building(village_id, farm.id)

func _report_village_eras(vm: Node, era: Node, vid_a: int, vid_b: int, sm: Node) -> void:
	var va: VillageManager.Village = vm.get_village(vid_a)
	var vb: VillageManager.Village = vm.get_village(vid_b)
	if va and vb:
		_log("  tick %d: A=%s (%d XP) B=%s (%d XP) humans=%d" % [
			sm.sim_tick_count, va.era_id, va.era_xp, vb.era_id, vb.era_xp, sm.get_human_count()
		])

func _milestone(text: String) -> void:
	_milestones.append(text)
	_log("OK: " + text)

func _log(text: String) -> void:
	print(text)

func _fail(errors: Array) -> void:
	for e in errors:
		_issues.append(e)
	_print_report({})
	quit(1)

func _print_report(snap: Dictionary) -> void:
	print("")
	print("========== FULL GAME TRACE REPORT ==========")
	print("")
	print("Milestones:")
	for m in _milestones:
		print("  + %s" % m)
	print("")
	for entry in snap.get("villages", []):
		print("Village %d: %s | era=%s (L%d) xp=%d members=%d food=%d" % [
			entry.id, entry.name, entry.era_id, entry.era_level,
			entry.era_xp, entry.members, entry.food
		])
	if snap.has("humans"):
		print("Humans alive: %d" % snap.humans)
		print("")
	if _issues.is_empty():
		print("FULL_GAME_TRACE: PASS (no problems found)")
	else:
		print("Problems found (%d):" % _issues.size())
		for issue in _issues:
			print("  ! %s" % issue)
		print("")
		print("FULL_GAME_TRACE: FAIL (%d issues)" % _issues.size())
