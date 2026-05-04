class_name CloverSeed extends SeedItem

func _init() -> void:
	id = "clover_seed"
	display_name = "Graine de trefle"
	description = "Plante pionniere specialiste de la fertilite."
	icon = load("res://assets/plants/seeds/Clover_seed_pouch_small_brown.png")
	plant_id = "clover"
	plant_type = "pioneer"
	stackable = true
	max_stack = 99
	hours_humidity_lasts = 12
	hours_dry_to_die = 6
	hours_to_stage_2 = 12
	hours_to_stage_3 = 24
	hours_in_stage_3_before_death = 24
	fertility_on_planting = 0.5
	fertility_released_on_death = 0.8
	fertility_released_on_harvest = 0.5
	stage_textures = [
		load("res://assets/plants/clover/clover_stage_1.png"),
		load("res://assets/plants/clover/clover_stage_2.png"),
		load("res://assets/plants/clover/clover_stage_3.png")
	]
	world_sprite = stage_textures[0]
