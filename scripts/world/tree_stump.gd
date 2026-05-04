class_name TreeStump extends StaticBody2D

@export var max_hits: int = 2
@export var wood_drop_count_min: int = 1
@export var wood_drop_count_max: int = 3
@export var wood_drop_id: String = "basic_wood"

var current_hits: int = 0

signal stump_destroyed(grid_position: Vector2i)

func _ready() -> void:
	add_to_group("stumps")

func take_hit(player) -> void:
	# Vérifie que le joueur utilise une hache en bois
	if player and player.has_method("get_equipped_tool"):
		var equipped_tool = player.get_equipped_tool()
		if not equipped_tool or equipped_tool.id != "wooden_axe":
			_show_error_notification(player, "Il faut une hache !")
			return
	
	current_hits += 1
	_play_hit_feedback()
	
	if current_hits >= max_hits:
		_destroy(player)

func _play_hit_feedback() -> void:
	var sprite = get_node_or_null("Sprite2D")
	if not sprite:
		return
	
	var original_modulate = sprite.modulate
	var flash_tween = create_tween()
	flash_tween.tween_property(sprite, "modulate", Color(1.7, 1.45, 1.15, 1), 0.05)
	flash_tween.tween_property(sprite, "modulate", original_modulate, 0.05)
	
	var original_pos = sprite.position
	var shake_tween = create_tween()
	shake_tween.set_loops(3)
	shake_tween.tween_property(sprite, "position", original_pos + Vector2(randf_range(-2, 2), randf_range(-1, 1)), 0.033)
	shake_tween.tween_callback(func(): sprite.position = original_pos)
	
	_spawn_wood_particles(3)

func _destroy(player) -> void:
	var drop_count = randi_range(wood_drop_count_min, wood_drop_count_max)
	var wood_drop = ItemRegistry.create_instance(wood_drop_id)
	var added = player.inventory.add_item(wood_drop, drop_count)
	
	if added > 0:
		_show_pickup_notification(player, "+" + str(added) + " " + wood_drop.display_name)
	else:
		_show_pickup_notification(player, "Inventaire plein", true)
	
	var grid_pos = _get_grid_position()
	GridManager.free_cell(grid_pos)
	TerrainManager.set_obstacle(grid_pos, false)
	stump_destroyed.emit(grid_pos)
	
	_spawn_wood_particles(8, true)
	
	var sprite = get_node_or_null("Sprite2D")
	if sprite:
		var destroy_tween = create_tween()
		destroy_tween.set_parallel(true)
		destroy_tween.tween_property(sprite, "modulate:a", 0.0, 0.2)
		destroy_tween.tween_property(sprite, "scale", Vector2(0.75, 0.75), 0.2)
		destroy_tween.set_parallel(false)
		destroy_tween.tween_callback(queue_free)
	else:
		queue_free()

func _spawn_wood_particles(count: int, large: bool = false) -> void:
	for i in range(count):
		var particle = ColorRect.new()
		particle.custom_minimum_size = Vector2(4, 4) if large else Vector2(3, 3)
		particle.color = Color(0.55, 0.33, 0.16, 0.85)
		particle.z_index = 10
		particle.global_position = global_position + Vector2(randf_range(-7, 7), randf_range(-6, 5))
		get_parent().add_child(particle)
		
		var tween = particle.create_tween()
		tween.set_parallel(true)
		tween.tween_property(particle, "position", particle.position + Vector2(randf_range(-16, 16), randf_range(-14, 8)), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(particle, "modulate:a", 0.0, 0.25)
		tween.set_parallel(false)
		tween.tween_callback(particle.queue_free)

func _show_pickup_notification(player, text: String, is_error: bool = false) -> void:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color.RED if is_error else Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)
	label.z_index = 100
	label.position = player.global_position + Vector2(-30, -40)
	player.get_parent().add_child(label)
	
	var tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 30, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tween.set_parallel(false)
	tween.tween_callback(label.queue_free)

func _get_grid_position() -> Vector2i:
	return GridManager.world_to_grid(global_position)

func _show_error_notification(player, text: String) -> void:
	if not player:
		return
	
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)
	label.z_index = 100
	label.position = player.global_position + Vector2(-40, -50)
	player.get_parent().add_child(label)
	
	var tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 20, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.6).set_delay(0.2)
	tween.set_parallel(false)
	tween.tween_callback(label.queue_free)
