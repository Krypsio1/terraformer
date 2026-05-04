class_name MossSeed extends SeedItem

func _init() -> void:
	id = "moss_seed"
	display_name = "Spores de mousse"
	description = "Plante pionniere resistante a la secheresse."
	icon = load("res://assets/plants/seeds/Moss_spore_pouch_small_grey-g.png")
	plant_id = "moss"
	plant_type = "pioneer"
	stackable = true
	max_stack = 99
	hours_humidity_lasts = 24
	hours_dry_to_die = 12
	hours_to_stage_2 = 12
	hours_to_stage_3 = 24
	hours_in_stage_3_before_death = 24
	fertility_on_planting = 0.4
	fertility_released_on_death = 0.4
	fertility_released_on_harvest = 0.25
	stage_textures = [
		load("res://assets/plants/moss/moss_stage_1.png"),
		load("res://assets/plants/moss/moss_stage_2.png"),
		load("res://assets/plants/moss/moss_stage_3.png")
	]
	world_sprite = stage_textures[0]
