extends Node2D

# === CONFIGURATION MAP ===
const TILE_SIZE = 32
const WORLD_WIDTH = 120
const WORLD_HEIGHT = 80

# === CONFIGURATION SOL (5 tiles) ===
# Répartition : floor1=80%, floor2=8%, floor3=6%, floor4=4%, floor5=2%
const FLOOR_WEIGHTS = {
	"floor1": 0.80,  # Base principale dominante
	"floor2": 0.08,  # Variante principale
	"floor3": 0.06,  # Variante secondaire
	"floor4": 0.04,  # Variante d'accent
	"floor5": 0.02   # Variante rare
}

# Paramètres de génération organique
const BLOB_MIN_SIZE = 2      # Taille min d'une nappe (en tiles)
const BLOB_MAX_SIZE = 6      # Taille max d'une nappe (en tiles)
const ISOLATED_TILE_CHANCE = 0.015  # Chance de tile isolée (1.5%)

# === CONFIGURATION ROCHERS ===
const ROCK_SPAWN_CHANCE = 0.12
const ROCK_MIN_DISTANCE = 2.0

const STUMP_SPAWN_CHANCE = 0.06
const STUMP_MIN_DISTANCE = ROCK_MIN_DISTANCE

# === CONFIGURATION HERBES MORTES ===
var dead_bush_count: int = 0  # Calculé dynamiquement (110% des rochers)
@export var dead_bush_scene: PackedScene

@onready var ground_container = $GroundContainer
@onready var props_container = $PropsContainer

var ground_variants = []
var rock_sprite = null
var stump_sprite = null
var rock_positions = []
var stump_positions = []
var dead_bush_positions = []
var ground_map = []  # Grille 2D pour stocker les indices de tiles

func _ready():
	# Initialise le terrain en état "dead"
	GridManager.clear()
	TerrainManager.initialize_map(WORLD_WIDTH, WORLD_HEIGHT)
	var terrain_overlay = get_node_or_null("TerrainOverlay")
	if terrain_overlay and terrain_overlay.has_method("_refresh_all_cells"):
		terrain_overlay.call_deferred("_refresh_all_cells")
	
	load_assets()
	generate_world()

func load_assets():
	# Charge les 5 tiles de sol (floor1 à floor5)
	for i in range(1, 6):
		var path = "res://assets/floor" + str(i) + ".png"
		if ResourceLoader.exists(path):
			ground_variants.append(load(path))
		else:
			ground_variants.append(create_placeholder_ground(i))
	
	# Charge le sprite de rocher
	var rock_path = "res://assets/rock1.png"
	if ResourceLoader.exists(rock_path):
		rock_sprite = load(rock_path)
	else:
		rock_sprite = create_placeholder_rock()
	
	var stump_path = "res://assets/tree_stump.png"
	if ResourceLoader.exists(stump_path):
		stump_sprite = load(stump_path)
	else:
		stump_sprite = create_placeholder_rock()

func create_placeholder_ground(variant: int) -> Texture2D:
	var img = Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGB8)
	var base_color = Color(0.7 - variant * 0.05, 0.55 - variant * 0.04, 0.35 - variant * 0.03)
	img.fill(base_color)
	
	# Ajoute des variations de pixels
	for y in range(TILE_SIZE):
		for x in range(TILE_SIZE):
			if randf() < 0.3:
				var noise_val = randf_range(-0.1, 0.1)
				var pixel_color = base_color + Color(noise_val, noise_val, noise_val * 0.5)
				img.set_pixel(x, y, pixel_color)
	
	return ImageTexture.create_from_image(img)

func create_placeholder_rock() -> Texture2D:
	var img = Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	
	# Dessine un rocher simple
	var center_x = TILE_SIZE / 2.0
	var center_y = TILE_SIZE / 2.0
	var radius = TILE_SIZE / 3.0
	
	for y in range(TILE_SIZE):
		for x in range(TILE_SIZE):
			var dx = x - center_x
			var dy = y - center_y
			var dist = sqrt(dx * dx + dy * dy)
			
			if dist < radius + randf_range(-3, 3):
				var rock_color = Color(0.4, 0.35, 0.3, 1.0)
				rock_color = rock_color + Color(randf_range(-0.1, 0.1), randf_range(-0.1, 0.1), randf_range(-0.1, 0.1), 0)
				img.set_pixel(x, y, rock_color)
	
	return ImageTexture.create_from_image(img)

func generate_world():
	# === SOL DÉSACTIVÉ ===
	# Le sol est maintenant généré par GroundLayer (TileMapLayer + ground_generator.gd)
	# avec transitions douces par bruit Simplex
	
	# === ROCHERS ===
	rock_positions.clear()
	for y in range(WORLD_HEIGHT):
		for x in range(WORLD_WIDTH):
			if randf() < ROCK_SPAWN_CHANCE:
				if can_place_rock(x, y):
					create_rock(x, y)
					rock_positions.append(Vector2(x, y))
	
	stump_positions.clear()
	for y in range(WORLD_HEIGHT):
		for x in range(WORLD_WIDTH):
			if randf() < STUMP_SPAWN_CHANCE:
				if can_place_stump(x, y):
					create_tree_stump(x, y)
					stump_positions.append(Vector2(x, y))
	
	# === HERBES MORTES (10% de plus que les rochers) ===
	dead_bush_count = int(rock_positions.size() * 1.1)
	spawn_dead_bushes()
	
	print("World: ", rock_positions.size(), " rochers, ", stump_positions.size(), " souches, ", dead_bush_positions.size(), " herbes mortes placées")

# Initialise la grille avec floor1 partout
func initialize_ground_map():
	ground_map.clear()
	for y in range(WORLD_HEIGHT):
		var row = []
		for x in range(WORLD_WIDTH):
			row.append(0)  # 0 = floor1
		ground_map.append(row)

# Ajoute des nappes organiques irrégulières
func add_organic_blobs(variant_index: int, target_percentage: float):
	var total_tiles = WORLD_WIDTH * WORLD_HEIGHT
	var target_count = int(total_tiles * target_percentage)
	var placed_count = 0
	var attempts = 0
	var max_attempts = target_count * 3  # Limite pour éviter boucle infinie
	
	while placed_count < target_count and attempts < max_attempts:
		attempts += 1
		
		# Choisit un point de départ aléatoire
		var start_x = randi() % WORLD_WIDTH
		var start_y = randi() % WORLD_HEIGHT
		
		# Vérifie que c'est encore floor1
		if ground_map[start_y][start_x] != 0:
			continue
		
		# Crée une nappe organique depuis ce point
		var blob_size = randi_range(BLOB_MIN_SIZE, BLOB_MAX_SIZE)
		placed_count += create_organic_blob(start_x, start_y, variant_index, blob_size)

# Crée une nappe organique irrégulière depuis un point
func create_organic_blob(start_x: int, start_y: int, variant_index: int, max_size: int) -> int:
	var tiles_to_fill = []
	var filled_tiles = []
	
	# Démarre avec le point initial
	tiles_to_fill.append(Vector2i(start_x, start_y))
	
	while tiles_to_fill.size() > 0 and filled_tiles.size() < max_size:
		# Prend une tile aléatoire dans la liste (pas FIFO = forme plus organique)
		var rand_index = randi() % tiles_to_fill.size()
		var current = tiles_to_fill[rand_index]
		tiles_to_fill.remove_at(rand_index)
		
		var cx = current.x
		var cy = current.y
		
		# Vérifie validité
		if cx < 0 or cx >= WORLD_WIDTH or cy < 0 or cy >= WORLD_HEIGHT:
			continue
		if ground_map[cy][cx] != 0:  # Déjà occupé
			continue
		if filled_tiles.has(current):
			continue
		
		# Remplit cette tile
		ground_map[cy][cx] = variant_index
		filled_tiles.append(current)
		
		# Ajoute les voisins avec probabilité décroissante
		# Plus on s'éloigne du centre, moins on a de chance d'ajouter
		var growth_chance = 0.7 - (float(filled_tiles.size()) / float(max_size)) * 0.5
		
		# 4 directions (haut, bas, gauche, droite)
		var neighbors = [
			Vector2i(cx, cy - 1),
			Vector2i(cx, cy + 1),
			Vector2i(cx - 1, cy),
			Vector2i(cx + 1, cy)
		]
		
		# Parfois ajoute aussi les diagonales (forme plus organique)
		if randf() < 0.3:
			neighbors.append(Vector2i(cx - 1, cy - 1))
			neighbors.append(Vector2i(cx + 1, cy - 1))
			neighbors.append(Vector2i(cx - 1, cy + 1))
			neighbors.append(Vector2i(cx + 1, cy + 1))
		
		for neighbor in neighbors:
			if randf() < growth_chance:
				if not tiles_to_fill.has(neighbor):
					tiles_to_fill.append(neighbor)
	
	return filled_tiles.size()

# Ajoute quelques tiles isolées aléatoires
func add_isolated_tiles():
	for y in range(WORLD_HEIGHT):
		for x in range(WORLD_WIDTH):
			if ground_map[y][x] == 0:  # Seulement sur floor1
				if randf() < ISOLATED_TILE_CHANCE:
					# Choisit une variante aléatoire (floor2-5)
					var variant = randi_range(1, 4)
					ground_map[y][x] = variant

# Génère les sprites depuis la grille
func create_ground_sprites():
	for y in range(WORLD_HEIGHT):
		for x in range(WORLD_WIDTH):
			var variant_index = ground_map[y][x]
			create_ground_tile(x, y, variant_index)

func create_ground_tile(grid_x: int, grid_y: int, variant_index: int):
	var sprite = Sprite2D.new()
	sprite.texture = ground_variants[variant_index]
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(grid_x * TILE_SIZE, grid_y * TILE_SIZE)
	sprite.centered = false
	ground_container.add_child(sprite)

# Vérifie si on peut placer un rocher à cette position
func can_place_rock(x: int, y: int) -> bool:
	var pos = Vector2(x, y)
	for existing_pos in rock_positions:
		var distance = pos.distance_to(existing_pos)
		if distance < ROCK_MIN_DISTANCE:
			return false
	return true

func can_place_stump(x: int, y: int) -> bool:
	var cell_pos = Vector2i(x, y)
	if not GridManager.is_cell_free(cell_pos):
		return false
	
	var pos = Vector2(x, y)
	for existing_pos in stump_positions:
		if pos.distance_to(existing_pos) < STUMP_MIN_DISTANCE:
			return false
	for existing_pos in rock_positions:
		if pos.distance_to(existing_pos) < STUMP_MIN_DISTANCE:
			return false
	return true

func create_rock(grid_x: int, grid_y: int):
	var cell_pos = Vector2i(grid_x, grid_y)
	
	# Enregistre la cellule comme occupée dans GridManager
	
	# Marque la cellule comme obstacle dans TerrainManager
	TerrainManager.set_obstacle(cell_pos, true)
	
	# StaticBody2D pour la collision
	var rock_body = StaticBody2D.new()
	
	# Attache le script Rock pour la gestion du minage
	var rock_script = load("res://scripts/world/rock.gd")
	rock_body.set_script(rock_script)
	
	var base_pos = Vector2(grid_x * TILE_SIZE + TILE_SIZE / 2.0, grid_y * TILE_SIZE + TILE_SIZE / 2.0)
	rock_body.position = base_pos
	
	# === COLLISION ===
	var collision_shape = CollisionShape2D.new()
	var circle_shape = CircleShape2D.new()
	circle_shape.radius = 12.0  # Rayon de collision adapté au rocher 32x32
	collision_shape.shape = circle_shape
	collision_shape.position = Vector2(0, -2)  # Légèrement surélevé pour alignement avec sprite
	
	# === OMBRE DE CONTACT ===
	# Ombre subtile sous le rocher pour effet de profondeur
	var shadow = Sprite2D.new()
	shadow.texture = rock_sprite
	shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	
	# Configuration ombre : sombre, légèrement agrandie, semi-transparente
	shadow.modulate = Color(0.15, 0.12, 0.10, 0.35)  # Très sombre, opacité 35%
	shadow.scale = Vector2(1.08, 0.85)  # Légèrement élargie, aplatie
	shadow.position = Vector2(1.5, 4.0)  # Décalée légèrement en bas à droite
	shadow.z_index = -1  # Derrière le rocher
	
	# === ROCHER ===
	var sprite = Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture = rock_sprite
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	
	# Variation aléatoire pour éviter répétition
	# Rotation aléatoire légère (-15° à +15°)
	sprite.rotation_degrees = randf_range(-15.0, 15.0)
	
	# Flip horizontal aléatoire (50% de chance)
	if randf() < 0.5:
		sprite.flip_h = true
	
	# Légère variation d'échelle (95% à 105%)
	var scale_variation = randf_range(0.95, 1.05)
	sprite.scale = Vector2(scale_variation, scale_variation)
	
	# Teinte légèrement plus chaude pour intégration avec le sol désertique
	# Ajoute une touche de beige/ocre subtile
	sprite.modulate = Color(1.0, 0.98, 0.92, 1.0)  # Légèrement chaud
	
	# Position ajustée légèrement vers le haut pour "poser sur le sol"
	sprite.position = Vector2(0, -2)  # Légèrement surélevé
	sprite.z_index = 0
	
	# Assemblage
	rock_body.add_child(collision_shape)
	rock_body.add_child(shadow)
	rock_body.add_child(sprite)
	props_container.add_child(rock_body)
	GridManager.occupy_cell(cell_pos, rock_body)

func create_tree_stump(grid_x: int, grid_y: int):
	var cell_pos = Vector2i(grid_x, grid_y)
	TerrainManager.set_obstacle(cell_pos, true)
	
	var stump_body = StaticBody2D.new()
	var stump_script = load("res://scripts/world/tree_stump.gd")
	stump_body.set_script(stump_script)
	stump_body.position = Vector2(grid_x * TILE_SIZE + TILE_SIZE / 2.0, grid_y * TILE_SIZE + TILE_SIZE / 2.0)
	
	var collision_shape = CollisionShape2D.new()
	var circle_shape = CircleShape2D.new()
	circle_shape.radius = 11.0
	collision_shape.shape = circle_shape
	collision_shape.position = Vector2(0, 1)
	
	var shadow = Sprite2D.new()
	shadow.texture = stump_sprite
	shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shadow.modulate = Color(0.16, 0.10, 0.06, 0.3)
	shadow.scale = Vector2(1.05, 0.82)
	shadow.position = Vector2(1.5, 4.0)
	shadow.z_index = -1
	
	var sprite = Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture = stump_sprite
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.rotation_degrees = randf_range(-8.0, 8.0)
	if randf() < 0.5:
		sprite.flip_h = true
	var scale_variation = randf_range(0.95, 1.05)
	sprite.scale = Vector2(scale_variation, scale_variation)
	sprite.position = Vector2(0, -1)
	sprite.z_index = 0
	
	stump_body.add_child(collision_shape)
	stump_body.add_child(shadow)
	stump_body.add_child(sprite)
	props_container.add_child(stump_body)
	GridManager.occupy_cell(cell_pos, stump_body)

func spawn_dead_bushes():
	if not dead_bush_scene:
		push_warning("World: dead_bush_scene non assignée, skip spawn herbes mortes")
		return
	
	dead_bush_positions.clear()
	var placed_count = 0
	var max_attempts_per_bush = 5
	
	# Position du joueur au démarrage pour éviter de spawn trop près
	var player = get_node_or_null("Player")
	var player_cell = Vector2i(WORLD_WIDTH / 2, WORLD_HEIGHT / 2)  # Centre par défaut
	if player:
		player_cell = GridManager.world_to_grid(player.global_position)
	
	for i in range(dead_bush_count):
		var attempts = 0
		var placed = false
		
		while attempts < max_attempts_per_bush and not placed:
			attempts += 1
			
			# Position aléatoire (évite les bordures)
			var x = randi_range(1, WORLD_WIDTH - 2)
			var y = randi_range(1, WORLD_HEIGHT - 2)
			var cell_pos = Vector2i(x, y)
			
			# Vérifie distance du joueur (rayon de 3 cases minimum)
			var dist_to_player = max(abs(cell_pos.x - player_cell.x), abs(cell_pos.y - player_cell.y))
			if dist_to_player < 3:
				continue
			
			# Vérifie que la cellule est libre
			if not GridManager.is_cell_free(cell_pos):
				continue
			
			# Vérifie qu'aucune autre herbe morte n'est trop proche (4-connexité)
			if is_bush_too_close(cell_pos):
				continue
			
			# Place l'herbe morte
			create_dead_bush(cell_pos)
			dead_bush_positions.append(Vector2(x, y))
			placed_count += 1
			placed = true

func is_bush_too_close(cell_pos: Vector2i) -> bool:
	# Vérifie les 4 cases adjacentes
	var neighbors = [
		Vector2i(cell_pos.x, cell_pos.y - 1),
		Vector2i(cell_pos.x, cell_pos.y + 1),
		Vector2i(cell_pos.x - 1, cell_pos.y),
		Vector2i(cell_pos.x + 1, cell_pos.y)
	]
	
	for neighbor in neighbors:
		for bush_pos in dead_bush_positions:
			if Vector2i(bush_pos.x, bush_pos.y) == neighbor:
				return true
	
	return false

func create_dead_bush(cell_pos: Vector2i):
	var bush = dead_bush_scene.instantiate()
	
	# Position mondiale au centre de la cellule
	var world_pos = GridManager.grid_to_world(cell_pos)
	bush.position = world_pos
	
	# Ajoute au monde
	props_container.add_child(bush)
	
	# Marque la cellule comme occupée
	GridManager.occupy_cell(cell_pos, bush)
	TerrainManager.set_obstacle(cell_pos, true)
