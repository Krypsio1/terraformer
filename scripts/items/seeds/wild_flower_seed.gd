class_name WildFlowerSeed extends SeedItem

func _init() -> void:
	id = "wild_flower_seed"
	display_name = "Graine de fleur sauvage"
	description = "Plante pionniere lente, belle mais peu fertile."
	icon = load("res://assets/plants/seeds/Wild_flower_seed_pouch_small.png")
	plant_id = "wild_flower"
	plant_type = "pioneer"
	stackable = true
	max_stack = 99
	hours_humidity_lasts = 12
	hours_dry_to_die = 4
	hours_to_stage_2 = 12
	hours_to_stage_3 = 24
	hours_in_stage_3_before_death = 24
	fertility_on_planting = 0.3
	fertility_released_on_death = 0.3
	fertility_released_on_harvest = 0.2
	stage_textures = [
		load("res://assets/plants/wild_flower/wild_flower_stage_1.png"),
		load("res://assets/plants/wild_flower/wild_flower_stage_2.png"),
		load("res://assets/plants/wild_flower/wild_flower_stage_3.png")
	]
	world_sprite = stage_textures[0]
