class_name WildGrassSeed extends SeedItem

func _init():
	id = "wild_grass_seed"
	display_name = "Graine d'herbe folle"
	description = "Une graine de plante pionniere. Pousse meme sur sol pauvre."
	icon = load("res://assets/plants/seeds/Wild_grass_seed_pouch_small_b.png")
	plant_id = "wild_grass"
	plant_type = "pioneer"
	stackable = true
	max_stack = 99
	place_stamina_cost = 3.0
	hours_humidity_lasts = 24
	hours_dry_to_die = 6
	hours_to_stage_2 = 12
	hours_to_stage_3 = 24
	hours_in_stage_3_before_death = 24
	fertility_on_planting = 0.5
	fertility_released_on_death = 0.5
	fertility_released_on_harvest = 0.3
	stage_textures = [
		load("res://assets/plants/wild_grass/wild_grass_stage_1.png"),
		load("res://assets/plants/wild_grass/wild_grass_stage_2.png"),
		load("res://assets/plants/wild_grass/wild_grass_stage_3.png")
	]
	world_sprite = stage_textures[0]
