extends CanvasLayer

@onready var day_label: Label = $ClockWidget/BackgroundPanel/DayLabel
@onready var time_label: Label = $ClockWidget/BackgroundPanel/TimeLabel
@onready var phase_label: Label = $ClockWidget/BackgroundPanel/PhaseLabel
@onready var pause_label: Label = $PauseLabel
@onready var day_notification: Label = $DayNotification

var _notification_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_controls_ignore_mouse(self)
	GameTime.time_changed.connect(_on_time_changed)
	GameTime.day_passed.connect(_on_day_passed)
	GameTime.day_phase_changed.connect(_on_phase_changed)
	GameTime.pause_changed.connect(_on_pause_changed)
	_refresh()
	_on_pause_changed(GameTime.time_paused)

func _make_controls_ignore_mouse(node: Node) -> void:
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_make_controls_ignore_mouse(child)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_pause"):
		GameTime.toggle_pause()
		get_viewport().set_input_as_handled()

func _on_time_changed(hour: int, minute: int) -> void:
	time_label.text = "%02d:%02d" % [hour, minute]

func _on_day_passed(day: int) -> void:
	day_label.text = "Jour %d" % day
	_show_day_notification(day)

func _on_phase_changed(phase: String) -> void:
	match phase:
		"morning":
			time_label.modulate = Color(1.0, 0.95, 0.7)
			phase_label.text = "Matin"
		"day":
			time_label.modulate = Color(1.0, 1.0, 1.0)
			phase_label.text = "Jour"
		"evening":
			time_label.modulate = Color(1.0, 0.7, 0.5)
			phase_label.text = "Soir"
		"night":
			time_label.modulate = Color(0.6, 0.7, 1.0)
			phase_label.text = "Nuit"

func _on_pause_changed(paused: bool) -> void:
	pause_label.visible = paused

func _refresh() -> void:
	day_label.text = "Jour %d" % GameTime.current_day
	time_label.text = GameTime.format_time()
	_on_phase_changed(GameTime.get_current_phase())
	day_notification.visible = false

func _show_day_notification(day: int) -> void:
	if _notification_tween != null and _notification_tween.is_valid():
		_notification_tween.kill()
	
	day_notification.text = "Jour %d" % day
	day_notification.modulate.a = 0.0
	day_notification.visible = true
	
	_notification_tween = create_tween()
	_notification_tween.set_parallel(false)
	_notification_tween.tween_property(day_notification, "modulate:a", 1.0, 0.5)
	_notification_tween.tween_interval(2.0)
	_notification_tween.tween_property(day_notification, "modulate:a", 0.0, 0.5)
	_notification_tween.tween_callback(func(): day_notification.visible = false)
