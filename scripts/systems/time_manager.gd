extends Node

var day: float = 0.0
var season: int = 0  # 0=spring, 1=summer, 2=autumn, 3=winter
var year: int = 1
var time_of_day: float = 0.5  # 0=midnight, 0.5=noon
var paused: bool = false
var speed_multiplier: float = 1.0

const SEASON_NAMES: Array = ["Spring", "Summer", "Autumn", "Winter"]

signal day_changed(new_day: int)
signal season_changed(new_season: int)
signal year_changed(new_year: int)

func _ready() -> void:
	EventBus.sim_paused.connect(_on_sim_paused)
	EventBus.sim_speed_changed.connect(_on_sim_speed_changed)

func _process(delta: float) -> void:
	if paused or speed_multiplier <= 0.0:
		return
	var scaled := delta * speed_multiplier
	_advance_time(scaled)

func _advance_time(dt: float) -> void:
	var old_day := int(day)
	var old_season := season
	var old_year := year

	day += dt / GameConfig.SECONDS_PER_DAY
	time_of_day = fmod(day, 1.0)

	if int(day) != old_day:
		day_changed.emit(int(day))

	var total_days := int(day)
	season = (total_days / GameConfig.DAYS_PER_SEASON) % 4
	year = 1 + total_days / (GameConfig.DAYS_PER_SEASON * 4)

	if season != old_season:
		season_changed.emit(season)
		ChronicleManager.log_custom("The season turns to %s." % SEASON_NAMES[season])

	if year != old_year:
		year_changed.emit(year)

func get_year() -> int:
	return year

func get_season_name() -> String:
	return SEASON_NAMES[season]

func get_time_label() -> String:
	var hour := int(time_of_day * 24)
	return "Year %d, %s, Day %d" % [year, get_season_name(), int(day) % GameConfig.DAYS_PER_SEASON + 1]

func get_temperature_modifier() -> float:
	match season:
		0: return 0.0    # spring
		1: return 0.15  # summer
		2: return 0.0   # autumn
		3: return -0.2  # winter
	return 0.0

func get_day_night_factor() -> float:
	# 0=night, 1=day
	return clampf(sin(time_of_day * TAU) * 0.5 + 0.5, 0.0, 1.0)

func _on_sim_paused(p: bool) -> void:
	paused = p

func _on_sim_speed_changed(speed: float) -> void:
	speed_multiplier = speed

func serialize() -> Dictionary:
	return {
		"day": day,
		"season": season,
		"year": year,
		"time_of_day": time_of_day,
	}

func deserialize(data: Dictionary) -> void:
	day = data.get("day", 0.0)
	season = data.get("season", 0)
	year = data.get("year", 1)
	time_of_day = data.get("time_of_day", 0.5)
