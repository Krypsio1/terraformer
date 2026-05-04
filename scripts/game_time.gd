extends Node

@export var seconds_per_in_game_minute: float = 0.6
@export var start_hour: int = 6

var current_day: int = 1
var current_hour: int = 6
var current_minute: int = 0
var time_paused: bool = false
var time_speed: float = 1.0

signal time_changed(hour: int, minute: int)
signal hour_passed(hour: int)
signal day_passed(day: int)
signal day_phase_changed(phase: String)
signal pause_changed(paused: bool)

var _accumulated_time: float = 0.0
var _last_phase: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	current_hour = start_hour
	current_minute = 0
	_last_phase = get_current_phase()
	time_changed.emit(current_hour, current_minute)
	day_phase_changed.emit(_last_phase)

func _process(delta: float) -> void:
	if time_paused:
		return
	
	_accumulated_time += delta * time_speed
	while _accumulated_time >= seconds_per_in_game_minute:
		_accumulated_time -= seconds_per_in_game_minute
		_advance_one_minute()

func _advance_one_minute() -> void:
	current_minute += 1
	if current_minute >= 60:
		current_minute = 0
		current_hour += 1
		if current_hour >= 24:
			current_hour = 0
			current_day += 1
			day_passed.emit(current_day)
		hour_passed.emit(current_hour)
	
	var new_phase = get_current_phase()
	if new_phase != _last_phase:
		_last_phase = new_phase
		day_phase_changed.emit(new_phase)
	
	time_changed.emit(current_hour, current_minute)

func get_current_phase() -> String:
	if current_hour >= 6 and current_hour < 10:
		return "morning"
	elif current_hour >= 10 and current_hour < 18:
		return "day"
	elif current_hour >= 18 and current_hour < 21:
		return "evening"
	return "night"

func get_total_minutes() -> int:
	return (current_day - 1) * 24 * 60 + current_hour * 60 + current_minute

func format_time() -> String:
	return "%02d:%02d" % [current_hour, current_minute]

func advance_one_hour() -> void:
	current_minute = 0
	current_hour += 1
	if current_hour >= 24:
		current_hour = 0
		current_day += 1
		day_passed.emit(current_day)
	
	hour_passed.emit(current_hour)
	
	var new_phase = get_current_phase()
	if new_phase != _last_phase:
		_last_phase = new_phase
		day_phase_changed.emit(new_phase)
	
	time_changed.emit(current_hour, current_minute)
	print("[Debug] Time advanced 1h -> Day ", current_day, " ", format_time(), " (", new_phase, ")")

func toggle_pause() -> void:
	time_paused = not time_paused
	pause_changed.emit(time_paused)
