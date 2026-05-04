extends CanvasModulate

var _current_tween: Tween

func _ready() -> void:
	GameTime.day_phase_changed.connect(_on_phase_changed)
	var current_phase = GameTime.get_current_phase()
	_apply_phase(current_phase, false)
	print("[CanvasModulate] Init with phase: ", current_phase, " color: ", color)

func _on_phase_changed(phase: String) -> void:
	print("[CanvasModulate] Phase received: ", phase, " applying color")
	_apply_phase(phase, true)

func _apply_phase(phase: String, animated: bool) -> void:
	var target_color = _get_color_for_phase(phase)
	if not animated:
		color = target_color
		return
	
	if _current_tween != null and _current_tween.is_valid():
		_current_tween.kill()
	
	_current_tween = create_tween()
	_current_tween.tween_property(self, "color", target_color, 2.5)

func _get_color_for_phase(phase: String) -> Color:
	match phase:
		"morning":
			return Color(1.0, 0.85, 0.65)
		"day":
			return Color(1.0, 1.0, 1.0)
		"evening":
			return Color(1.0, 0.65, 0.45)
		"night":
			return Color(0.35, 0.45, 0.75)
		_:
			return Color(1.0, 1.0, 1.0)
