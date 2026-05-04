extends CanvasLayer

var player

@onready var bar: ProgressBar = get_node_or_null("Bar")

func _ready() -> void:
	call_deferred("_try_auto_setup")

func _try_auto_setup() -> void:
	var scene = get_tree().current_scene
	if scene == null:
		return
	var p = scene.get_node_or_null("World/Player")
	if p == null:
		p = scene.get_node_or_null("Player")
	if p:
		setup(p)

func setup(p_player) -> void:
	player = p_player
	if not bar:
		return
	bar.max_value = player.max_stamina
	bar.value = player.stamina
	if not player.stamina_changed.is_connected(_on_stamina_changed):
		player.stamina_changed.connect(_on_stamina_changed)

func _on_stamina_changed(current: float, maximum: float) -> void:
	if not bar:
		return
	bar.max_value = maximum
	bar.value = current
