class_name Plant extends Node2D

signal harvested(grid_pos: Vector2i)
signal died(grid_pos: Vector2i, reason: String)
signal growth_stage_changed(grid_pos: Vector2i, stage: int)

@export var plant_id: String = ""
@export var plant_type: String = "pioneer"
@export var display_name: String = "Plante"
@export var stage_textures: Array[Texture2D] = []

@export var hours_to_stage_2: int = 12
@export var hours_to_stage_3: int = 24
@export var hours_in_stage_3_before_death: int = 24
@export var hours_humidity_lasts: int = 24
@export var hours_dry_to_die: int = 6
@export var fertility_on_planting: float = 0.5
@export var fertility_released_on_death: float = 0.5
@export var fertility_released_on_harvest: float = 0.3
@export var harvest_stamina_cost: float = 2.0
@export var water_warning_threshold: float = 0.35
@export var water_critical_threshold: float = 0.05

var planted_minute: int = 0
var dry_start_minute: int = -1
var current_stage: int = 1
var grid_pos: Vector2i = Vector2i.ZERO
var is_harvestable: bool = false
var is_dead: bool = false

var _sprite: Sprite2D
var _water_icon: Label
var current_tween: Tween = null
var harvest_pulse_tween: Tween = null
var water_icon_tween: Tween = null

func setup_from_seed(seed: SeedItem, target_cell: Vector2i) -> void:
	plant_id = seed.plant_id
	plant_type = seed.plant_type
	display_name = seed.display_name
	stage_textures = seed.stage_textures.duplicate()
	hours_to_stage_2 = seed.hours_to_stage_2
	hours_to_stage_3 = seed.hours_to_stage_3
	hours_in_stage_3_before_death = seed.hours_in_stage_3_before_death
	hours_humidity_lasts = seed.hours_humidity_lasts
	hours_dry_to_die = seed.hours_dry_to_die
	fertility_on_planting = seed.fertility_on_planting
	fertility_released_on_death = seed.fertility_released_on_death
	fertility_released_on_harvest = seed.fertility_released_on_harvest
	grid_pos = target_cell
	_update_sprite()

func _ready() -> void:
	add_to_group("plants")
	z_index = 1
	planted_minute = GameTime.get_total_minutes()
	if grid_pos == Vector2i.ZERO:
		grid_pos = _get_grid_position()
	_setup_sprite()
	_setup_water_icon()
	_update_sprite()
	_apply_initial_fertility()
	GameTime.hour_passed.connect(_on_hour_passed)
	TerrainManager.cell_changed.connect(_on_terrain_cell_changed)
	_update_water_icon()

func _exit_tree() -> void:
	_disconnect_game_time()
	_disconnect_terrain_signal()
	_stop_water_icon_pulse()

func _setup_sprite() -> void:
	var existing_sprite = get_node_or_null("Sprite2D")
	if existing_sprite is Sprite2D:
		_sprite = existing_sprite
	else:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite2D"
		add_child(_sprite)
	
	_sprite.centered = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.position = Vector2.ZERO
	_sprite.scale = Vector2.ONE
	_sprite.modulate = Color.WHITE

func _setup_water_icon() -> void:
	var existing_icon = get_node_or_null("WaterIcon")
	if existing_icon is Label:
		_water_icon = existing_icon
	else:
		_water_icon = Label.new()
		_water_icon.name = "WaterIcon"
		add_child(_water_icon)
	
	_water_icon.text = "💧"
	_water_icon.z_index = 20
	_water_icon.position = Vector2(-8, -34)
	_water_icon.visible = false
	_water_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_water_icon.add_theme_font_size_override("font_size", 16)
	_water_icon.add_theme_color_override("font_outline_color", Color.BLACK)
	_water_icon.add_theme_constant_override("outline_size", 3)

func _on_hour_passed(_hour: int) -> void:
	if is_dead:
		return
	
	_check_growth()
	_check_natural_death()
	if is_dead:
		return
	_check_humidity_loss()
	_check_dry_death()
	_update_water_icon()

func _on_terrain_cell_changed(pos: Vector2i, _cell) -> void:
	if pos == grid_pos:
		_update_water_icon()

func _apply_initial_fertility() -> void:
	var cell = TerrainManager.get_cell(grid_pos)
	if cell:
		TerrainManager.set_fertility(grid_pos, max(cell.fertility, fertility_on_planting))

func _check_humidity_loss() -> void:
	var cell = TerrainManager.get_cell(grid_pos)
	if not cell:
		return
	
	var loss_per_hour = 1.0 / float(max(hours_humidity_lasts, 1))
	var new_humidity = max(0.0, cell.humidity - loss_per_hour)
	TerrainManager.set_humidity(grid_pos, new_humidity)
	cell = TerrainManager.get_cell(grid_pos)
	
	if cell.humidity <= 0.0:
		if dry_start_minute < 0:
			dry_start_minute = GameTime.get_total_minutes()
	else:
		dry_start_minute = -1

func _check_dry_death() -> void:
	if dry_start_minute < 0:
		return
	
	var current = GameTime.get_total_minutes()
	var dry_hours = float(current - dry_start_minute) / 60.0
	if dry_hours >= hours_dry_to_die:
		_die("dry")

func _check_growth() -> void:
	var cell = TerrainManager.get_cell(grid_pos)
	if not cell or cell.humidity <= 0.0:
		return
	
	var current = GameTime.get_total_minutes()
	var hours_alive = float(current - planted_minute) / 60.0
	var new_stage = current_stage
	
	if hours_alive >= hours_to_stage_3:
		new_stage = 3
	elif hours_alive >= hours_to_stage_2:
		new_stage = 2
	else:
		new_stage = 1
	
	if new_stage != current_stage:
		_set_stage(new_stage)
		if new_stage == 3:
			is_harvestable = true

func _check_natural_death() -> void:
	if current_stage < 3:
		return
	
	var current = GameTime.get_total_minutes()
	var hours_alive = float(current - planted_minute) / 60.0
	var death_threshold = hours_to_stage_3 + hours_in_stage_3_before_death
	if hours_alive >= death_threshold:
		_die("natural")

func harvest(player) -> void:
	if not is_harvestable or is_dead:
		return
	if player and player.has_method("use_stamina"):
		if not player.use_stamina(harvest_stamina_cost):
			_show_world_label("Pas assez d'endurance", Color(1.0, 0.35, 0.25), global_position + Vector2(-38, -36))
			return
	
	is_dead = true
	_disconnect_game_time()
	_stop_harvestable_pulse()
	_hide_water_icon()
	
	var cell = TerrainManager.get_cell(grid_pos)
	if cell:
		TerrainManager.add_fertility(grid_pos, fertility_released_on_harvest)
	
	var organic_matter = ItemRegistry.create_instance("organic_matter")
	if organic_matter and player and player.inventory:
		var added = player.inventory.add_item(organic_matter, 1)
		if added > 0:
			_show_harvest_label(player, "Matiere organique +1")
		else:
			_show_harvest_label(player, "Inventaire plein")
	
	_show_fertility_label(fertility_released_on_harvest, Color(0.55, 1.0, 0.45))
	_release_cell()
	harvested.emit(grid_pos)
	_animate_harvest()

func _die(reason: String) -> void:
	if is_dead:
		return
	
	is_dead = true
	_disconnect_game_time()
	_stop_harvestable_pulse()
	_hide_water_icon()
	
	var fertility_amount = fertility_released_on_death
	if reason == "dry":
		fertility_amount *= 0.5
	
	var cell = TerrainManager.get_cell(grid_pos)
	if cell:
		TerrainManager.add_fertility(grid_pos, fertility_amount)
	
	_show_fertility_label(fertility_amount, _get_death_label_color(reason))
	_release_cell()
	died.emit(grid_pos, reason)
	_animate_death(reason)

func _release_cell() -> void:
	GridManager.free_cell(grid_pos)
	TerrainManager.set_obstacle(grid_pos, false)

func _disconnect_game_time() -> void:
	if GameTime.hour_passed.is_connected(_on_hour_passed):
		GameTime.hour_passed.disconnect(_on_hour_passed)

func _disconnect_terrain_signal() -> void:
	if TerrainManager.cell_changed.is_connected(_on_terrain_cell_changed):
		TerrainManager.cell_changed.disconnect(_on_terrain_cell_changed)

func _update_water_icon() -> void:
	if not _water_icon or is_dead:
		return
	
	var cell = TerrainManager.get_cell(grid_pos)
	var humidity := 0.0
	if cell:
		humidity = cell.humidity
	
	var should_show = humidity <= water_warning_threshold
	_water_icon.visible = should_show
	if not should_show:
		_stop_water_icon_pulse()
		return
	
	if humidity <= water_critical_threshold:
		_water_icon.modulate = Color(1.0, 0.45, 0.25, 1.0)
	else:
		_water_icon.modulate = Color(0.25, 0.75, 1.0, 1.0)
	
	_start_water_icon_pulse()

func _start_water_icon_pulse() -> void:
	if water_icon_tween != null and water_icon_tween.is_valid():
		return
	
	_water_icon.scale = Vector2.ONE
	water_icon_tween = create_tween()
	water_icon_tween.set_loops()
	water_icon_tween.tween_property(_water_icon, "position:y", -38.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	water_icon_tween.tween_property(_water_icon, "position:y", -34.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _stop_water_icon_pulse() -> void:
	if water_icon_tween != null and water_icon_tween.is_valid():
		water_icon_tween.kill()
	if _water_icon:
		_water_icon.position = Vector2(-8, -34)

func _hide_water_icon() -> void:
	if not _water_icon:
		return
	_stop_water_icon_pulse()
	_water_icon.visible = false

func _set_stage(stage: int) -> void:
	current_stage = clamp(stage, 1, max(stage_textures.size(), 1))
	growth_stage_changed.emit(grid_pos, current_stage)
	_animate_stage_growth(current_stage)

func _update_sprite() -> void:
	if not _sprite:
		return
	
	if stage_textures.size() > 0:
		var texture_index = clamp(current_stage - 1, 0, stage_textures.size() - 1)
		_sprite.texture = stage_textures[texture_index]

func play_planting_feedback() -> void:
	_animate_birth()

func _animate_birth() -> void:
	if not _sprite:
		return
	
	_kill_current_tween()
	_sprite.scale = Vector2.ZERO
	_sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)
	
	current_tween = create_tween()
	current_tween.set_parallel(true)
	current_tween.tween_property(_sprite, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	current_tween.tween_property(_sprite, "modulate:a", 1.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _animate_stage_growth(new_stage: int) -> void:
	if not _sprite:
		_update_sprite()
		return
	
	_kill_current_tween()
	current_tween = create_tween()
	current_tween.set_parallel(false)
	
	current_tween.set_parallel(true)
	current_tween.tween_property(_sprite, "scale", Vector2(1.15, 0.85), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	current_tween.tween_property(_sprite, "modulate", Color(1.5, 1.5, 1.5, 1.0), 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	current_tween.set_parallel(false)
	current_tween.tween_callback(func():
		_set_stage_texture(new_stage)
		_sprite.scale = Vector2(0.7, 1.3)
		_sprite.modulate = Color(1.25, 1.25, 1.25, 1.0)
		_spawn_leaf_particles(4, Color(0.45, 0.9, 0.35, 0.9), true)
	)
	
	current_tween.set_parallel(true)
	current_tween.tween_property(_sprite, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	current_tween.tween_property(_sprite, "modulate", Color.WHITE, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	current_tween.set_parallel(false)
	if new_stage == 3:
		current_tween.tween_callback(func(): call_deferred("_animate_maturity"))

func _animate_maturity() -> void:
	if not _sprite or is_dead:
		return
	
	_kill_current_tween()
	current_tween = create_tween()
	current_tween.set_parallel(true)
	current_tween.tween_property(_sprite, "modulate", Color(1.15, 1.15, 1.15, 1.0), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	current_tween.set_parallel(false)
	for i in range(3):
		current_tween.tween_property(_sprite, "scale", Vector2(1.05, 1.05), 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		current_tween.tween_property(_sprite, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	current_tween.set_parallel(true)
	current_tween.tween_property(_sprite, "modulate", Color.WHITE, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	current_tween.set_parallel(false)
	current_tween.tween_callback(_start_harvestable_pulse)

func _animate_death(reason: String) -> void:
	_kill_current_tween()
	
	if not _sprite:
		queue_free()
		return
	
	current_tween = create_tween()
	current_tween.set_parallel(false)
	
	if reason == "natural":
		current_tween.set_parallel(true)
		current_tween.tween_property(_sprite, "scale", Vector2(1.1, 1.1), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		current_tween.tween_property(_sprite, "modulate", Color(1.2, 1.4, 1.0, 1.0), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		current_tween.set_parallel(false)
	else:
		_sprite.modulate = Color(0.9, 0.72, 0.38, 1.0)
	
	current_tween.tween_callback(func():
		if reason == "natural":
			_spawn_leaf_particles(5, Color(0.45, 0.8, 0.28, 0.9), false)
		else:
			_spawn_dust_particles(5)
	)
	current_tween.set_parallel(true)
	current_tween.tween_property(_sprite, "scale", Vector2(0.85, 0.6), 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	current_tween.tween_property(_sprite, "modulate", Color(0.6, 0.5, 0.4, 0.0), 0.8).from(Color(1.0, 0.85, 0.5, 1.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	current_tween.set_parallel(false)
	current_tween.tween_callback(queue_free)

func _animate_harvest() -> void:
	_kill_current_tween()
	
	if not _sprite:
		queue_free()
		return
	
	_spawn_leaf_particles(4, Color(0.55, 1.0, 0.35, 0.9), true)
	current_tween = create_tween()
	current_tween.set_parallel(false)
	current_tween.tween_property(_sprite, "scale", Vector2(1.3, 0.9), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	current_tween.tween_property(_sprite, "scale", Vector2(0.8, 1.2), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	current_tween.set_parallel(true)
	current_tween.tween_property(_sprite, "modulate:a", 0.0, 0.4)
	current_tween.tween_property(_sprite, "scale", Vector2(0.5, 0.5), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	current_tween.set_parallel(false)
	current_tween.tween_callback(queue_free)

func _start_harvestable_pulse() -> void:
	_stop_harvestable_pulse()
	if not _sprite:
		return
	
	harvest_pulse_tween = create_tween()
	harvest_pulse_tween.set_loops()
	harvest_pulse_tween.tween_property(_sprite, "scale", Vector2(1.05, 1.05), 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	harvest_pulse_tween.tween_property(_sprite, "scale", Vector2.ONE, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _stop_harvestable_pulse() -> void:
	if harvest_pulse_tween != null and harvest_pulse_tween.is_valid():
		harvest_pulse_tween.kill()

func _kill_current_tween() -> void:
	if current_tween != null and current_tween.is_valid():
		current_tween.kill()

func _set_stage_texture(stage: int) -> void:
	if _sprite and stage_textures.size() > 0:
		var texture_index = clamp(stage - 1, 0, stage_textures.size() - 1)
		_sprite.texture = stage_textures[texture_index]

func _spawn_leaf_particles(count: int, color: Color, fly_up: bool) -> void:
	if not get_parent():
		return
	
	for i in range(count):
		var particle = ColorRect.new()
		particle.custom_minimum_size = Vector2(3, 3)
		particle.color = color
		particle.position = global_position + Vector2(randf_range(-5, 5), randf_range(-6, 4))
		particle.z_index = 10
		get_parent().add_child(particle)
		
		var end_y = particle.position.y + randf_range(8, 16)
		if fly_up:
			end_y = particle.position.y - randf_range(10, 20)
		
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(particle, "position:x", particle.position.x + randf_range(-14, 14), 0.55).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(particle, "position:y", end_y, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if fly_up else Tween.EASE_IN)
		tween.tween_property(particle, "rotation_degrees", randf_range(-120, 120), 0.55)
		tween.tween_property(particle, "modulate:a", 0.0, 0.45).set_delay(0.1)
		tween.set_parallel(false)
		tween.tween_callback(particle.queue_free)

func _spawn_dust_particles(count: int) -> void:
	if not get_parent():
		return
	
	for i in range(count):
		var particle = ColorRect.new()
		particle.custom_minimum_size = Vector2(3, 3)
		particle.color = Color(0.55, 0.4, 0.22, 0.75)
		particle.position = global_position + Vector2(randf_range(-6, 6), randf_range(-4, 6))
		particle.z_index = 10
		get_parent().add_child(particle)
		
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(particle, "position", particle.position + Vector2(randf_range(-12, 12), randf_range(4, 12)), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(particle, "scale", Vector2(1.8, 1.8), 0.5)
		tween.tween_property(particle, "modulate:a", 0.0, 0.45)
		tween.set_parallel(false)
		tween.tween_callback(particle.queue_free)

func _get_death_label_color(reason: String) -> Color:
	if reason == "dry":
		return Color(0.95, 0.55, 0.22)
	return Color(0.55, 1.0, 0.45)

func _show_harvest_label(player, text: String) -> void:
	var label_pos = global_position + Vector2(-42, -50)
	if player:
		label_pos = player.global_position + Vector2(-42, -48)
	_show_world_label(text, Color(0.65, 1.0, 0.55), label_pos)

func _show_fertility_label(amount: float, color: Color) -> void:
	_show_world_label("+%.2f fertilite" % amount, color, global_position + Vector2(-28, -32))

func _show_world_label(text: String, color: Color, label_pos: Vector2) -> void:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)
	label.z_index = 100
	label.position = label_pos
	label.scale = Vector2(0.85, 0.85)
	
	get_parent().add_child(label)
	
	var tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "scale", Vector2(1.08, 1.08), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position:y", label.position.y - 28, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.8).set_delay(0.2)
	tween.set_parallel(false)
	tween.tween_callback(label.queue_free)

func _get_grid_position() -> Vector2i:
	return GridManager.world_to_grid(global_position)
