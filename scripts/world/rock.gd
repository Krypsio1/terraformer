class_name Rock extends StaticBody2D

@export var max_hits: int = 3
@export var ore_drop_count_min: int = 1
@export var ore_drop_count_max: int = 3
@export var ore_drop_id: String = "stone_ore"

var current_hits: int = 0

signal rock_hit(remaining_hits: int)
signal rock_destroyed(grid_position: Vector2i)

func _ready():
	add_to_group("rocks")

func take_hit(player) -> void:
	current_hits += 1
	rock_hit.emit(max_hits - current_hits)
	_play_hit_feedback()
	
	if current_hits >= max_hits:
		_destroy(player)

func _play_hit_feedback() -> void:
	# Shake du sprite + flash blanc
	var sprite = get_node_or_null("Sprite2D")
	if not sprite:
		return
	
	# Flash blanc
	var original_modulate = sprite.modulate
	var flash_tween = create_tween()
	flash_tween.tween_property(sprite, "modulate", Color(2, 2, 2, 1), 0.05)
	flash_tween.tween_property(sprite, "modulate", original_modulate, 0.05)
	
	# Shake
	var original_pos = sprite.position
	var shake_tween = create_tween()
	shake_tween.set_loops(3)
	shake_tween.tween_property(sprite, "position", original_pos + Vector2(randf_range(-2, 2), randf_range(-2, 2)), 0.033)
	shake_tween.tween_callback(func(): sprite.position = original_pos)
	
	# Particules d'impact
	_spawn_impact_particles(3)

func _destroy(player) -> void:
	# Drop le minerai via ItemRegistry
	var drop_count = randi_range(ore_drop_count_min, ore_drop_count_max)
	var ore_drop = ItemRegistry.create_instance(ore_drop_id)
	var added = player.inventory.add_item(ore_drop, drop_count)
	
	# Notification
	if added > 0:
		_show_pickup_notification(player, "+" + str(added) + " " + ore_drop.display_name)
	else:
		_show_pickup_notification(player, "Inventaire plein", true)
	
	# Libère la cellule
	var grid_pos = _get_grid_position()
	GridManager.free_cell(grid_pos)
	TerrainManager.set_obstacle(grid_pos, false)
	
	rock_destroyed.emit(grid_pos)
	
	# Screen shake
	_shake_camera()
	
	# Effet de destruction
	_play_destroy_effect()
	
	# Fade out + destruction
	var sprite = get_node_or_null("Sprite2D")
	if sprite:
		var destroy_tween = create_tween()
		destroy_tween.set_parallel(true)
		destroy_tween.tween_property(sprite, "modulate:a", 0.0, 0.2)
		destroy_tween.tween_property(sprite, "scale", Vector2(0.7, 0.7), 0.2)
		destroy_tween.set_parallel(false)
		destroy_tween.tween_callback(queue_free)
	else:
		queue_free()

func _play_destroy_effect() -> void:
	# Particules plus grosses
	_spawn_impact_particles(8, true)

func _spawn_impact_particles(count: int, large: bool = false) -> void:
	for i in range(count):
		var particle = Node2D.new()
		particle.z_index = 10
		
		# Position de départ : sur le rocher
		particle.global_position = global_position + Vector2(randf_range(-8, 8), randf_range(-8, 8))
		
		get_parent().add_child(particle)
		
		# Direction aléatoire
		var direction = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
		var distance = randf_range(15, 30) if large else randf_range(10, 20)
		var target_pos = particle.position + direction * distance
		
		# Dessine le cercle gris (avant l'animation)
		var size = randf_range(4, 6) if large else randf_range(2, 3)
		var draw_func = func():
			particle.draw_circle(Vector2.ZERO, size, Color(0.4, 0.35, 0.3, 0.8))
		particle.draw.connect(draw_func)
		particle.queue_redraw()
		
		# Animation - IMPORTANT: tween créé sur la particule elle-même
		var tween = particle.create_tween()
		tween.set_parallel(true)
		tween.tween_property(particle, "position", target_pos, 0.3 if large else 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(particle, "modulate:a", 0.0, 0.3 if large else 0.2)
		
		# Callback pour détruire après la fin
		tween.set_parallel(false)
		tween.tween_callback(particle.queue_free)

func _shake_camera() -> void:
	var camera = get_tree().get_first_node_in_group("player").get_node_or_null("Camera2D")
	if not camera:
		return
	
	var original_offset = camera.offset
	var shake_tween = create_tween()
	
	for i in range(6):
		var random_offset = Vector2(randf_range(-3, 3), randf_range(-3, 3))
		shake_tween.tween_property(camera, "offset", random_offset, 0.025)
	
	shake_tween.tween_property(camera, "offset", original_offset, 0.05)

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
	
	# Animation montante + fade - IMPORTANT: tween créé sur le label lui-même
	var tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 30, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_delay(0.3)
	
	# Callback pour détruire après la fin de l'animation
	tween.set_parallel(false)
	tween.tween_callback(label.queue_free)

func _get_grid_position() -> Vector2i:
	return GridManager.world_to_grid(global_position)
