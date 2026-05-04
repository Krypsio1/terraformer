extends StaticBody2D

func _ready() -> void:
	add_to_group("wells")
	z_index = 1

func interact(player) -> void:
	if player == null or not player.has_method("get_equipped_tool"):
		return
	
	var tool = player.get_equipped_tool()
	if tool == null:
		return
	
	if tool.has_method("refill_charges"):
		tool.refill_charges()
		_show_refill_label(player, "Arrosoir rempli")
	elif tool.has_method("refill_water"):
		tool.refill_water()
		_show_refill_label(player, "Arrosoir rempli")

func _show_refill_label(player, text: String) -> void:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.35, 0.75, 1.0))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)
	label.z_index = 100
	label.position = player.global_position + Vector2(-38, -44)
	player.get_parent().add_child(label)
	
	var tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 24, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.25)
	tween.set_parallel(false)
	tween.tween_callback(label.queue_free)
