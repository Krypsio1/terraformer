class_name DeadBush extends Node2D

@export var max_hits: int = 1
@export var min_seeds: int = 1
@export var max_seeds: int = 3
@export var seed_weights: Dictionary = {
	"wild_grass_seed": 50,
	"moss_seed": 25,
	"clover_seed": 18,
	"wild_flower_seed": 7
}

var current_hits: int = 0

signal bush_destroyed(grid_position: Vector2i)

func _ready() -> void:
	add_to_group("dead_bushes")

func take_hit(player) -> void:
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
	flash_tween.tween_property(sprite, "modulate", Color(1.4, 1.2, 0.8, 1), 0.05)
	flash_tween.tween_property(sprite, "modulate", original_modulate, 0.05)
	var original_pos = sprite.position
	var shake_tween = create_tween()
	shake_tween.set_loops(3)
	shake_tween.tween_property(sprite, "position", original_pos + Vector2(randf_range(-2, 2), randf_range(-1, 1)), 0.033)
	shake_tween.tween_callback(func(): sprite.position = original_pos)

func _destroy(player) -> void:
	var grid_pos = _get_grid_position()
	bush_destroyed.emit(grid_pos)
	if player and player.has_method("use_stamina"):
		player.use_stamina(1.0)
	_drop_seeds(player)
	_play_destroy_effect()
	GridManager.free_cell(grid_pos)
	TerrainManager.set_obstacle(grid_pos, false)
	await get_tree().create_timer(0.25).timeout
	queue_free()

func _play_destroy_effect() -> void:
	var sprite = get_node_or_null("Sprite2D")
	if sprite:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(sprite, "modulate:a", 0.0, 0.2)
		tween.tween_property(sprite, "scale", Vector2(0.7, 0.7), 0.2)
	_spawn_particles()

func _spawn_particles() -> void:
	for i in range(6):
		var particle = ColorRect.new()
		particle.custom_minimum_size = Vector2(3, 3)
		particle.color = Color(0.45, 0.35, 0.18, 0.8)
		particle.position = global_position + Vector2(randf_range(-6, 6), randf_range(-6, 4))
		particle.z_index = 10
		get_parent().add_child(particle)
		var tween = particle.create_tween()
		tween.set_parallel(true)
		tween.tween_property(particle, "position", particle.position + Vector2(randf_range(-14, 14), randf_range(-12, 8)), 0.4)
		tween.tween_property(particle, "modulate:a", 0.0, 0.3).set_delay(0.1)
		tween.set_parallel(false)
		tween.tween_callback(particle.queue_free)

func _drop_seeds(player) -> void:
	if not player or not player.inventory:
		return
	var seed_count = randi_range(min_seeds, max_seeds)
	var dropped_seeds = {}
	for i in range(seed_count):
		var seed_id = _pick_weighted(seed_weights)
		var seed = ItemRegistry.create_instance(seed_id)
		if seed:
			var added = player.inventory.add_item(seed, 1)
			if added > 0:
				dropped_seeds[seed_id] = dropped_seeds.get(seed_id, 0) + 1
			else:
				_show_pickup_label(player, "Inventaire plein", 0, Color.RED)
				return
	var delay = 0.0
	for seed_id in dropped_seeds:
		var seed = ItemRegistry.create_instance(seed_id)
		if seed:
			_show_pickup_label(player, seed.display_name, dropped_seeds[seed_id], Color(0.6, 1.0, 0.6), delay)
			delay += 0.15

func _pick_weighted(weights: Dictionary) -> String:
	var total = 0
	for w in weights.values():
		total += w
	var roll = randi_range(1, total)
	var current = 0
	for key in weights:
		current += weights[key]
		if roll <= current:
			return key
	return weights.keys()[0]

func _show_pickup_label(player, text: String, count: int, color: Color = Color.WHITE, delay: float = 0.0) -> void:
	await get_tree().create_timer(delay).timeout
	var label = Label.new()
	label.text = "+%d %s" % [count, text] if count > 0 else text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)
	label.z_index = 100
	label.position = player.global_position + Vector2(-30, -40)
	player.get_parent().add_child(label)
	var tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 30, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.8).set_delay(0.2)
	tween.set_parallel(false)
	tween.tween_callback(label.queue_free)

func _get_grid_position() -> Vector2i:
	return GridManager.world_to_grid(global_position)
