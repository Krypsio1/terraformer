extends CanvasLayer

var player

func setup(p_player) -> void:
	player = p_player
	if player and player.inventory:
		if not player.inventory.inventory_changed.is_connected(_on_inventory_changed):
			player.inventory.inventory_changed.connect(_on_inventory_changed)
	if player and player.has_signal("tool_equipped") and not player.tool_equipped.is_connected(_on_tool_equipped):
		player.tool_equipped.connect(_on_tool_equipped)
	_update()

func _ready() -> void:
	var world = get_tree().current_scene
	if world:
		var p = world.get_node_or_null("World/Player") if world.has_node("World/Player") else world.get_node_or_null("Player")
		if p:
			setup(p)

func _on_inventory_changed(_slot_index: int) -> void:
	_update()

func _on_tool_equipped(tool) -> void:
	if tool is ToolItem:
		if tool.has_signal("charges_changed") and not tool.charges_changed.is_connected(_on_tool_resource_changed):
			tool.charges_changed.connect(_on_tool_resource_changed)
		if tool.has_signal("durability_changed") and not tool.durability_changed.is_connected(_on_tool_resource_changed):
			tool.durability_changed.connect(_on_tool_resource_changed)
	_update()

func _on_tool_resource_changed(_current: int, _maximum: int) -> void:
	_update()

func _update() -> void:
	var icon: TextureRect = get_node_or_null("Container/ToolSlot/ToolIcon")
	var label: Label = get_node_or_null("Container/ToolSlot/ToolLabel")
	var water_bar: ProgressBar = get_node_or_null("Container/ToolSlot/Bars/WaterBar")
	var durability_bar: ProgressBar = get_node_or_null("Container/ToolSlot/Bars/DurabilityBar")
	
	var tool = player.get_equipped_tool() if player and player.has_method("get_equipped_tool") else null
	
	if icon:
		icon.texture = tool.icon if tool and tool.icon else null
	if label:
		label.text = tool.display_name if tool else "---"
	if water_bar:
		water_bar.visible = tool is ToolItem and tool.max_charges > 0
		if water_bar.visible:
			water_bar.max_value = tool.max_charges
			water_bar.value = tool.current_charges
	if durability_bar:
		durability_bar.visible = tool is ToolItem and tool.max_durability > 0
		if durability_bar.visible:
			durability_bar.max_value = tool.max_durability
			durability_bar.value = tool.current_durability
