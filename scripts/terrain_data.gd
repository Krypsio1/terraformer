class_name TerrainCell extends Resource

# === PROPRIÉTÉS DU TERRAIN ===
@export var humidity: float = 0.0      # 0.0 = sec, 1.0 = saturé
@export var fertility: float = 0.0     # 0.0 = stérile, 1.0 = riche
@export var life: float = 0.0          # 0.0 = mort, 1.0 = florissant
@export var has_obstacle: bool = false # rocher, débris, etc.

# === MÉTHODES ===

# Retourne un label lisible de l'état du terrain
func get_state_label() -> String:
	if has_obstacle:
		return "blocked"
	
	# Moyenne des 3 valeurs pour déterminer l'état général
	var avg = (humidity + fertility + life) / 3.0
	
	# Classification par seuils
	if avg < 0.1:
		return "dead"
	elif avg < 0.3:
		return "arid"
	elif avg < 0.5:
		return "dry"
	elif avg < 0.7:
		return "moist"
	elif avg < 0.9:
		return "fertile"
	else:
		return "thriving"

# Retourne une description complète pour debug
func get_debug_info() -> String:
	return "State: %s | Humidity: %.2f | Fertility: %.2f | Life: %.2f | Obstacle: %s" % [
		get_state_label(),
		humidity,
		fertility,
		life,
		"Yes" if has_obstacle else "No"
	]
