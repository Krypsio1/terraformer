class_name SeedItem extends PlaceableItem

@export var plant_id: String = ""
@export var plant_type: String = "pioneer"
@export var stage_textures: Array[Texture2D] = []
@export var hours_to_stage_2: int = 12
@export var hours_to_stage_3: int = 24
@export var hours_in_stage_3_before_death: int = 24
@export var hours_humidity_lasts: int = 24
@export var hours_dry_to_die: int = 6
@export var fertility_on_planting: float = 0.5
@export var fertility_released_on_death: float = 0.5
@export var fertility_released_on_harvest: float = 0.3

func _init() -> void:
	world_scene = load("res://scenes/world/plant.tscn")
	place_stamina_cost = 3.0

func can_place(player, target_cell: Vector2i) -> bool:
	if player and player.stamina < place_stamina_cost:
		return false
	if not TerrainManager.cells.has(target_cell):
		return false
	if not GridManager.is_cell_free(target_cell):
		return false
	var terrain = TerrainManager.get_cell(target_cell)
	return terrain != null and not terrain.has_obstacle

func place(player, target_cell: Vector2i) -> void:
	if not can_place(player, target_cell):
		return
	if world_scene == null:
		world_scene = load("res://scenes/world/plant.tscn")
	if world_scene == null:
		return
	
	var plant = world_scene.instantiate()
	if plant.has_method("setup_from_seed"):
		plant.setup_from_seed(self, target_cell)
	plant.position = GridManager.grid_to_world(target_cell)
	
	var world = player.get_parent()
	var props_container = world.get_node_or_null("PropsContainer")
	if props_container:
		props_container.add_child(plant)
	else:
		world.add_child(plant)
	
	GridManager.occupy_cell(target_cell, plant)
	if player and player.has_method("use_stamina"):
		player.use_stamina(place_stamina_cost)
	if plant.has_method("play_planting_feedback"):
		plant.play_planting_feedback()

func plant(player, target_cell: Vector2i) -> void:
	place(player, target_cell)
