extends CharacterBody2D

signal tool_equipped(tool)
signal stamina_changed(current: float, maximum: float)

const SPEED: float = 150.0

@export var max_stamina: float = 100.0
@export var stamina_regen_per_second: float = 5.0
@export var stamina_regen_delay: float = 1.5

var stamina: float = 100.0
var time_since_last_action: float = 0.0
var last_direction: Vector2 = Vector2.DOWN
var equipped_tool_index: int = -1
var inventory: Inventory
var tool_cooldown_timer: float = 0.0
var _primary_action_consumed_this_frame: bool = false
var _tool_feedback_tween: Tween

@onready var animated_sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")
@onready var camera: Camera2D = get_node_or_null("Camera2D")
@onready var tool_sprite: Sprite2D = get_node_or_null("ToolHolder/ToolSprite")

func _ready() -> void:
	stamina = max_stamina
	if camera:
		camera.make_current()
	inventory = Inventory.new()
	inventory.size = 12
	inventory.initialize()
	_add_starting_items()
	equip_tool(0)
	stamina_changed.emit(stamina, max_stamina)

func _add_starting_items() -> void:
	var starting_items = [
		{"id": "wooden_axe", "quantity": 1},
		{"id": "wooden_pickaxe", "quantity": 1},
		{"id": "watering_can", "quantity": 1},
		{"id": "well", "quantity": 1}
	]
	for item_data in starting_items:
		var item = ItemRegistry.create_instance(item_data["id"])
		if item:
			inventory.add_item(item, item_data["quantity"])

func _process(delta: float) -> void:
	_primary_action_consumed_this_frame = false
	if Input.is_action_just_pressed("action_primary") and not _is_ui_blocking_world_input():
		use_equipped_tool()
		_primary_action_consumed_this_frame = true
	if Input.is_action_just_pressed("debug_advance_hour"):
		GameTime.advance_one_hour()
	if Input.is_action_just_pressed("zoom_in") and camera:
		camera.zoom = Vector2(3.5, 3.5)
	if Input.is_action_just_pressed("zoom_out") and camera:
		camera.zoom = Vector2(1.2, 1.2)
	if tool_cooldown_timer > 0.0:
		tool_cooldown_timer -= delta
	time_since_last_action += delta
	if time_since_last_action >= stamina_regen_delay and stamina < max_stamina:
		stamina = min(max_stamina, stamina + stamina_regen_per_second * delta)
		stamina_changed.emit(stamina, max_stamina)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("action_primary") and not _primary_action_consumed_this_frame and not _is_ui_blocking_world_input():
		use_equipped_tool()
	for i in range(9):
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_1 + i:
			equip_tool(i)

func _physics_process(_delta: float) -> void:
	var direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if direction != Vector2.ZERO:
		last_direction = direction
		velocity = direction * SPEED
		_update_animation("walk")
	else:
		velocity = Vector2.ZERO
		_update_animation("idle")
	move_and_slide()

func _update_animation(state: String) -> void:
	if not animated_sprite or not animated_sprite.sprite_frames:
		return
	var suffix = "south"
	if abs(last_direction.y) > abs(last_direction.x):
		suffix = "north" if last_direction.y < 0 else "south"
	else:
		suffix = "east" if last_direction.x > 0 else "west"
	var anim_name = state + "_" + suffix
	if animated_sprite.sprite_frames.has_animation(anim_name):
		animated_sprite.play(anim_name)

func use_equipped_tool() -> void:
	if tool_cooldown_timer > 0.0:
		return
	var target_cell = _get_target_cell()
	var tool = get_equipped_tool()
	
	var plant = get_plant_at_cell(target_cell)
	if plant and plant.get("is_harvestable") == true and plant.has_method("harvest"):
		plant.harvest(self)
		tool_cooldown_timer = 0.2
		return
	
	var bush = get_dead_bush_at_cell(target_cell)
	if bush and bush.has_method("take_hit"):
		bush.take_hit(self)
		tool_cooldown_timer = 0.2
		return
	
	if tool:
		if tool.id == "wooden_pickaxe":
			_use_pickaxe(tool, target_cell)
			return
		if tool.id == "wooden_axe":
			_use_axe(tool, target_cell)
			return
		if tool.id == "watering_can":
			_use_watering_can(tool, target_cell)
			return
		if tool.has_method("can_use") and not tool.can_use(self, target_cell):
			return
		if tool.has_method("use"):
			tool.use(self, target_cell)
			tool_cooldown_timer = tool.cooldown if tool is ToolItem else 0.2
			if tool is PlaceableItem:
				_remove_one_from_equipped_slot()
			update_tool_display()
			_show_tool_action_feedback(tool, 0.22)
			return

func _get_target_cell() -> Vector2i:
	var cursor = get_parent().get_node_or_null("GridCursor")
	if cursor and cursor.get("current_cell") != null:
		return cursor.current_cell
	return GridManager.world_to_grid(get_global_mouse_position())

func equip_tool(inventory_index: int) -> void:
	if inventory_index < 0 or inventory_index >= inventory.size:
		equipped_tool_index = -1
		tool_equipped.emit(null)
		return
	var slot = inventory.get_slot(inventory_index)
	if slot == null:
		equipped_tool_index = -1
		tool_equipped.emit(null)
		return
	var item = slot["item"]
	if not (item is ToolItem or item is PlaceableItem or item is SeedItem):
		equipped_tool_index = -1
		tool_equipped.emit(null)
		return
	equipped_tool_index = inventory_index
	tool_equipped.emit(item)
	update_tool_display()
	if item is ToolItem and item.has_signal("tool_broken"):
		if not item.is_connected("tool_broken", _on_tool_broken):
			item.connect("tool_broken", _on_tool_broken.bind(inventory_index))

func get_equipped_tool():
	if equipped_tool_index < 0:
		return null
	var slot = inventory.get_slot(equipped_tool_index)
	return slot["item"] if slot else null

func update_tool_display() -> void:
	if not tool_sprite:
		return
	var tool = get_equipped_tool()
	if tool and tool.icon:
		tool_sprite.texture = tool.icon
		tool_sprite.visible = false
		tool_sprite.centered = true
		tool_sprite.offset = Vector2.ZERO
		tool_sprite.z_index = 3
		_apply_held_tool_transform(tool)
	else:
		tool_sprite.visible = false

func _show_tool_action_feedback(tool, duration: float = 0.28) -> void:
	if not tool_sprite or tool == null or tool.icon == null:
		return
	if _tool_feedback_tween and _tool_feedback_tween.is_valid():
		_tool_feedback_tween.kill()
	tool_sprite.texture = tool.icon
	tool_sprite.visible = true
	tool_sprite.modulate.a = 1.0
	_apply_held_tool_transform(tool)
	_tool_feedback_tween = create_tween()
	_tool_feedback_tween.tween_interval(duration)
	_tool_feedback_tween.tween_property(tool_sprite, "modulate:a", 0.0, 0.12)
	_tool_feedback_tween.tween_callback(func():
		tool_sprite.visible = false
		tool_sprite.modulate.a = 1.0
	)

func _apply_held_tool_transform(tool) -> void:
	tool_sprite.rotation_degrees = 0.0
	tool_sprite.flip_h = false
	
	match tool.id:
		"watering_can":
			tool_sprite.scale = Vector2(0.42, 0.42)
			tool_sprite.position = Vector2(8, -12)
		"wooden_axe":
			tool_sprite.scale = Vector2(0.55, 0.55)
			tool_sprite.position = Vector2(9, -9)
			tool_sprite.rotation_degrees = -18.0
		"wooden_pickaxe":
			tool_sprite.scale = Vector2(0.55, 0.55)
			tool_sprite.position = Vector2(9, -9)
			tool_sprite.rotation_degrees = -18.0
		"well":
			tool_sprite.scale = Vector2(0.38, 0.38)
			tool_sprite.position = Vector2(8, -12)
		_:
			tool_sprite.scale = Vector2(0.5, 0.5)
			tool_sprite.position = Vector2(8, -10)

func use_stamina(amount: float) -> bool:
	if stamina < amount:
		return false
	stamina -= amount
	time_since_last_action = 0.0
	stamina_changed.emit(stamina, max_stamina)
	return true

func _remove_one_from_equipped_slot() -> void:
	if equipped_tool_index >= 0:
		inventory.remove_item(equipped_tool_index, 1)

func _on_tool_broken(tool_index: int) -> void:
	inventory.remove_item(tool_index, 1)
	if equipped_tool_index == tool_index:
		equipped_tool_index = -1
		tool_equipped.emit(null)
		update_tool_display()

func get_dead_bush_at_cell(cell: Vector2i):
	var occupant = _get_occupant_node(cell)
	if occupant and occupant.has_method("take_hit") and occupant.is_in_group("dead_bushes"):
		return occupant
	for bush in get_tree().get_nodes_in_group("dead_bushes"):
		if GridManager.world_to_grid(bush.global_position) == cell:
			return bush
	return null

func get_rock_at_cell(cell: Vector2i):
	var occupant = _get_occupant_node(cell)
	if occupant and occupant.has_method("take_hit") and occupant.is_in_group("rocks"):
		return occupant
	for rock in get_tree().get_nodes_in_group("rocks"):
		if GridManager.world_to_grid(rock.global_position) == cell:
			return rock
	return null

func get_stump_at_cell(cell: Vector2i):
	var occupant = _get_occupant_node(cell)
	if occupant and occupant.has_method("take_hit") and occupant.is_in_group("stumps"):
		return occupant
	for stump in get_tree().get_nodes_in_group("stumps"):
		if GridManager.world_to_grid(stump.global_position) == cell:
			return stump
	return null

func get_well_at_cell(cell: Vector2i):
	var occupant = _get_occupant_node(cell)
	if occupant and occupant.is_in_group("wells"):
		return occupant
	for well in get_tree().get_nodes_in_group("wells"):
		if GridManager.world_to_grid(well.global_position) == cell:
			return well
	return null

func get_plant_at_cell(cell: Vector2i):
	for plant in get_tree().get_nodes_in_group("plants"):
		if plant.get("grid_pos") == cell:
			return plant
	return null

func flash_cursor_green() -> void:
	var cursor = get_parent().get_node_or_null("GridCursor")
	if cursor and cursor.has_method("flash_green"):
		cursor.flash_green()

func _use_pickaxe(tool: ToolItem, target_cell: Vector2i) -> void:
	var rock = get_rock_at_cell(target_cell)
	if rock == null or not rock.has_method("take_hit"):
		return
	if not use_stamina(tool.stamina_cost):
		return
	rock.take_hit(self)
	tool.reduce_durability(1)
	tool_cooldown_timer = tool.cooldown
	update_tool_display()
	_show_tool_action_feedback(tool)

func _use_axe(tool: ToolItem, target_cell: Vector2i) -> void:
	var stump = get_stump_at_cell(target_cell)
	if stump == null or not stump.has_method("take_hit"):
		return
	if not use_stamina(tool.stamina_cost):
		return
	stump.take_hit(self)
	tool.reduce_durability(1)
	tool_cooldown_timer = tool.cooldown
	update_tool_display()
	_show_tool_action_feedback(tool)

func _use_watering_can(tool: ToolItem, target_cell: Vector2i) -> void:
	var well = get_well_at_cell(target_cell)
	if well and well.has_method("interact"):
		well.interact(self)
		tool_cooldown_timer = tool.cooldown
		update_tool_display()
		_show_tool_action_feedback(tool, 0.22)
		return
	if not TerrainManager.is_valid_cell(target_cell):
		return
	if tool.current_charges <= 0:
		return
	if not use_stamina(tool.stamina_cost):
		return
	TerrainManager.set_humidity(target_cell, 1.0)
	tool.consume_charge(1)
	tool_cooldown_timer = tool.cooldown
	update_tool_display()
	_show_tool_action_feedback(tool, 0.22)
	flash_cursor_green()

func _is_ui_blocking_world_input() -> bool:
	var root = get_tree().current_scene
	if root == null:
		return false
	var inventory_panel = root.get_node_or_null("InventoryPanel")
	return inventory_panel != null and inventory_panel.visible

func _get_occupant_node(cell: Vector2i):
	var occupant = GridManager.get_occupant(cell)
	if occupant is Node and is_instance_valid(occupant):
		return occupant
	return null
