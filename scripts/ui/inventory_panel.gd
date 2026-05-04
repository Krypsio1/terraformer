extends CanvasLayer

const SLOT_SIZE := Vector2(64, 64)
const VISIBLE_SLOT_COUNT := 12

var inventory: Inventory
var player
var current_tab: String = "inventory"
var slot_buttons: Array[Button] = []
var slot_quantity_labels: Array[Label] = []
var slot_durability_bars: Array[ProgressBar] = []
var slot_charge_bars: Array[ProgressBar] = []
var crafting_list: VBoxContainer

var recipes := [
	{
		"id": "wooden_pickaxe",
		"name": "Pioche en bois",
		"ingredients": {"basic_wood": 2, "stone_ore": 3}
	},
	{
		"id": "watering_can",
		"name": "Arrosoir",
		"ingredients": {"basic_wood": 2, "stone_ore": 5}
	},
	{
		"id": "wooden_axe",
		"name": "Hache en bois",
		"ingredients": {"basic_wood": 3}
	}
]

@onready var title_label: Label = get_node_or_null("Panel/MarginContainer/VBoxContainer/Title")
@onready var grid_container: GridContainer = get_node_or_null("Panel/MarginContainer/VBoxContainer/ContentContainer/LeftColumn/GridContainer")
@onready var right_column: VBoxContainer = get_node_or_null("Panel/MarginContainer/VBoxContainer/ContentContainer/RightColumn")
@onready var equipped_value: Label = get_node_or_null("Panel/MarginContainer/VBoxContainer/ContentContainer/RightColumn/StatsContainer/EquippedValue")
@onready var stamina_bar: ProgressBar = get_node_or_null("Panel/MarginContainer/VBoxContainer/ContentContainer/RightColumn/StatsContainer/StaminaBar")
@onready var tooltip: PanelContainer = get_node_or_null("Tooltip")
@onready var tooltip_name: Label = get_node_or_null("Tooltip/MarginContainer/VBoxContainer/ItemName")
@onready var tooltip_description: Label = get_node_or_null("Tooltip/MarginContainer/VBoxContainer/ItemDescription")
@onready var tooltip_cost: Label = get_node_or_null("Tooltip/MarginContainer/VBoxContainer/ToolCost")
@onready var player_preview: TextureRect = get_node_or_null("Panel/MarginContainer/VBoxContainer/ContentContainer/RightColumn/PreviewContainer/PreviewBackground/PlayerPreview")
@onready var help_label: Label = get_node_or_null("Panel/MarginContainer/VBoxContainer/HelpLabel")

func _ready() -> void:
	visible = false
	var background: Control = get_node_or_null("Background")
	var panel: Control = get_node_or_null("Panel")
	var equipped_label: Label = get_node_or_null("Panel/MarginContainer/VBoxContainer/ContentContainer/RightColumn/StatsContainer/EquippedLabel")
	if background:
		background.mouse_filter = Control.MOUSE_FILTER_STOP
	if panel:
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.offset_left = -380.0
		panel.offset_top = -260.0
		panel.offset_right = 380.0
		panel.offset_bottom = 260.0
	var preview_background: Control = get_node_or_null("Panel/MarginContainer/VBoxContainer/ContentContainer/RightColumn/PreviewContainer/PreviewBackground")
	if preview_background:
		preview_background.custom_minimum_size = Vector2(132, 132)
	if help_label:
		help_label.text = "Clic gauche pour equiper - I ou Echap pour fermer"
	if equipped_label:
		equipped_label.text = "Equipe :"
	_build_tabs()
	_build_inventory_slots()
	_build_crafting_view()
	_show_tab("inventory")
	_try_auto_setup()
	call_deferred("_try_auto_setup")

func setup(p_inventory: Inventory, p_player = null) -> void:
	inventory = p_inventory
	player = p_player
	if inventory:
		if not inventory.inventory_changed.is_connected(_on_inventory_changed):
			inventory.inventory_changed.connect(_on_inventory_changed)
		if not inventory.slot_changed.is_connected(_on_slot_changed):
			inventory.slot_changed.connect(_on_slot_changed)
	if player and player.has_signal("stamina_changed") and not player.stamina_changed.is_connected(_on_stamina_changed):
		player.stamina_changed.connect(_on_stamina_changed)
	if player and player.has_signal("tool_equipped") and not player.tool_equipped.is_connected(_on_tool_equipped):
		player.tool_equipped.connect(_on_tool_equipped)
	_refresh_player_preview()
	refresh()

func _try_auto_setup() -> void:
	var scene = get_tree().current_scene
	if scene == null:
		return
	var p = scene.get_node_or_null("World/Player")
	if p == null:
		p = scene.get_node_or_null("Player")
	if p != null and p.get("inventory") != null:
		setup(p.inventory, p)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		visible = not visible
		if visible:
			refresh()
	if event.is_action_pressed("close_ui"):
		visible = false

func _build_tabs() -> void:
	var vbox: VBoxContainer = get_node_or_null("Panel/MarginContainer/VBoxContainer")
	if vbox == null or vbox.get_node_or_null("Tabs") != null:
		return
	
	var tabs = HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 8)
	vbox.add_child(tabs)
	vbox.move_child(tabs, 1)
	
	var inventory_button = _make_tab_button("Inventaire", "inventory")
	var crafting_button = _make_tab_button("Fabrication", "crafting")
	tabs.add_child(inventory_button)
	tabs.add_child(crafting_button)

func _make_tab_button(text: String, tab_name: String) -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(120, 32)
	button.pressed.connect(_show_tab.bind(tab_name))
	return button

func _build_inventory_slots() -> void:
	if grid_container == null or not slot_buttons.is_empty():
		return
	
	for child in grid_container.get_children():
		child.queue_free()
	
	for i in range(VISIBLE_SLOT_COUNT):
		var button = Button.new()
		button.custom_minimum_size = SLOT_SIZE
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.expand_icon = true
		button.text = ""
		button.pressed.connect(_on_slot_pressed.bind(i))
		button.mouse_entered.connect(_show_slot_tooltip.bind(i))
		button.mouse_exited.connect(_hide_tooltip)
		
		var quantity_label = Label.new()
		quantity_label.name = "QuantityLabel"
		quantity_label.visible = false
		quantity_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		quantity_label.add_theme_font_size_override("font_size", 16)
		quantity_label.add_theme_color_override("font_color", Color.WHITE)
		quantity_label.add_theme_color_override("font_outline_color", Color.BLACK)
		quantity_label.add_theme_constant_override("outline_size", 3)
		quantity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		quantity_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		quantity_label.anchor_left = 0.0
		quantity_label.anchor_top = 0.0
		quantity_label.anchor_right = 1.0
		quantity_label.anchor_bottom = 1.0
		quantity_label.offset_left = 0.0
		quantity_label.offset_top = 0.0
		quantity_label.offset_right = -6.0
		quantity_label.offset_bottom = -4.0
		button.add_child(quantity_label)
		
		var charge_bar = _create_slot_bar(Color(0.25, 0.62, 1.0), -8.0, -4.0)
		var durability_bar = _create_slot_bar(Color(0.35, 0.9, 0.35), -4.0, 0.0)
		button.add_child(charge_bar)
		button.add_child(durability_bar)
		
		grid_container.add_child(button)
		slot_buttons.append(button)
		slot_quantity_labels.append(quantity_label)
		slot_charge_bars.append(charge_bar)
		slot_durability_bars.append(durability_bar)

func _build_crafting_view() -> void:
	var left_column: VBoxContainer = get_node_or_null("Panel/MarginContainer/VBoxContainer/ContentContainer/LeftColumn")
	if left_column == null or left_column.get_node_or_null("CraftingList") != null:
		return
	
	crafting_list = VBoxContainer.new()
	crafting_list.name = "CraftingList"
	crafting_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	crafting_list.add_theme_constant_override("separation", 10)
	left_column.add_child(crafting_list)
	
	for recipe in recipes:
		var row = HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 62)
		row.add_theme_constant_override("separation", 14)
		
		var text_box = VBoxContainer.new()
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_box.add_theme_constant_override("separation", 2)
		
		var name_label = Label.new()
		name_label.text = recipe["name"]
		name_label.add_theme_font_size_override("font_size", 20)
		name_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
		
		var ingredients_label = Label.new()
		ingredients_label.text = _format_ingredients(recipe["ingredients"])
		ingredients_label.add_theme_font_size_override("font_size", 13)
		ingredients_label.add_theme_color_override("font_color", Color(0.7, 0.66, 0.58))
		
		var craft_button = Button.new()
		craft_button.text = "Fabriquer"
		craft_button.custom_minimum_size = Vector2(130, 42)
		craft_button.pressed.connect(_craft_recipe.bind(recipe))
		
		text_box.add_child(name_label)
		text_box.add_child(ingredients_label)
		row.add_child(text_box)
		row.add_child(craft_button)
		crafting_list.add_child(row)

func _show_tab(tab_name: String) -> void:
	current_tab = tab_name
	if title_label:
		title_label.text = "Fabrication" if tab_name == "crafting" else "Inventaire"
	if grid_container:
		grid_container.columns = 4 if tab_name == "inventory" else 1
	if grid_container:
		grid_container.visible = tab_name == "inventory"
	if crafting_list:
		crafting_list.visible = tab_name == "crafting"
	if right_column:
		right_column.visible = tab_name == "inventory"
	if help_label:
		help_label.text = "Clic gauche pour equiper - I ou Echap pour fermer" if tab_name == "inventory" else "Fabrique les outils de base avec tes ressources - I ou Echap pour fermer"
	refresh()

func refresh() -> void:
	_refresh_inventory_slots()
	_refresh_stats()
	_refresh_crafting_buttons()

func _refresh_inventory_slots() -> void:
	if inventory == null:
		return
	
	for i in range(slot_buttons.size()):
		var button = slot_buttons[i]
		var quantity_label = slot_quantity_labels[i]
		var charge_bar = slot_charge_bars[i]
		var durability_bar = slot_durability_bars[i]
		var slot = inventory.get_slot(i)
		if slot == null:
			button.icon = null
			button.text = ""
			button.tooltip_text = ""
			button.modulate = Color.WHITE
			quantity_label.visible = false
			charge_bar.visible = false
			durability_bar.visible = false
			continue
		
		var item: Item = slot["item"]
		_connect_tool_resource_signals(item)
		button.icon = item.icon
		button.text = ""
		quantity_label.text = str(slot["quantity"])
		quantity_label.visible = slot["quantity"] > 1
		button.tooltip_text = item.display_name
		button.modulate = Color(1.0, 0.94, 0.35) if player and player.equipped_tool_index == i else Color.WHITE
		
		var tool_item = item as ToolItem
		charge_bar.visible = tool_item != null and tool_item.max_charges > 0
		if charge_bar.visible:
			charge_bar.max_value = tool_item.max_charges
			charge_bar.value = tool_item.current_charges
		
		durability_bar.visible = tool_item != null and tool_item.max_durability > 0
		if durability_bar.visible:
			durability_bar.max_value = tool_item.max_durability
			durability_bar.value = tool_item.current_durability

func _refresh_stats() -> void:
	if current_tab != "inventory":
		return
	if equipped_value:
		var tool = player.get_equipped_tool() if player and player.has_method("get_equipped_tool") else null
		equipped_value.text = tool.display_name if tool else "Aucun"
	if stamina_bar and player:
		stamina_bar.max_value = player.max_stamina
		stamina_bar.value = player.stamina

func _refresh_crafting_buttons() -> void:
	if crafting_list == null or inventory == null:
		return
	
	for i in range(min(crafting_list.get_child_count(), recipes.size())):
		var row = crafting_list.get_child(i)
		var craft_button = row.get_child(1) as Button
		craft_button.disabled = not _can_craft(recipes[i])

func _on_slot_pressed(index: int) -> void:
	if inventory == null or player == null:
		return
	var slot = inventory.get_slot(index)
	if slot == null:
		return
	if player.has_method("equip_tool"):
		player.equip_tool(index)
	refresh()

func _craft_recipe(recipe: Dictionary) -> void:
	if inventory == null or not _can_craft(recipe):
		return
	
	for item_id in recipe["ingredients"].keys():
		inventory.remove_item_by_id(item_id, recipe["ingredients"][item_id])
	
	var item = ItemRegistry.create_instance(recipe["id"])
	if item != null:
		inventory.add_item(item, 1)
	refresh()

func _can_craft(recipe: Dictionary) -> bool:
	if inventory == null:
		return false
	for item_id in recipe["ingredients"].keys():
		if inventory.count_item(item_id) < recipe["ingredients"][item_id]:
			return false
	return true

func _format_ingredients(ingredients: Dictionary) -> String:
	var parts: Array[String] = []
	for item_id in ingredients.keys():
		var item = ItemRegistry.create_instance(item_id)
		var name = item.display_name if item else item_id
		parts.append("%s x%d" % [name, ingredients[item_id]])
	return ", ".join(parts)

func _show_slot_tooltip(index: int) -> void:
	if tooltip == null or inventory == null:
		return
	var slot = inventory.get_slot(index)
	if slot == null:
		_hide_tooltip()
		return
	
	var item: Item = slot["item"]
	tooltip.visible = true
	tooltip.global_position = get_viewport().get_mouse_position() + Vector2(16, 16)
	if tooltip_name:
		tooltip_name.text = item.display_name
	if tooltip_description:
		tooltip_description.text = item.description
	if tooltip_cost:
		tooltip_cost.text = item.get_tooltip_info() if item.has_method("get_tooltip_info") else ""

func _hide_tooltip() -> void:
	if tooltip:
		tooltip.visible = false

func _on_inventory_changed(_slot_index: int = -1) -> void:
	refresh()

func _on_slot_changed(_slot_index: int) -> void:
	refresh()

func _on_stamina_changed(_current: float, _maximum: float) -> void:
	_refresh_stats()

func _on_tool_equipped(_tool) -> void:
	refresh()

func _on_tool_resource_changed(_current: int, _maximum: int) -> void:
	refresh()

func _refresh_player_preview() -> void:
	if not player_preview:
		return
	var preview_texture: Texture2D = null
	if player:
		var sprite: AnimatedSprite2D = player.get_node_or_null("AnimatedSprite2D")
		if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("idle_south"):
			preview_texture = sprite.sprite_frames.get_frame_texture("idle_south", 0)
	if preview_texture == null and ResourceLoader.exists("res://assets/characters1/rotations/south.png"):
		preview_texture = load("res://assets/characters1/rotations/south.png")
	player_preview.texture = preview_texture

func _create_slot_bar(fill_color: Color, offset_top_value: float, offset_bottom_value: float) -> ProgressBar:
	var bar = ProgressBar.new()
	bar.visible = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.anchor_left = 0.0
	bar.anchor_top = 1.0
	bar.anchor_right = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = 5.0
	bar.offset_right = -5.0
	bar.offset_top = offset_top_value
	bar.offset_bottom = offset_bottom_value
	
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.055, 0.045, 0.9)
	var fill = StyleBoxFlat.new()
	fill.bg_color = fill_color
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar

func _connect_tool_resource_signals(item: Item) -> void:
	var tool_item = item as ToolItem
	if tool_item == null:
		return
	if tool_item.has_signal("charges_changed") and not tool_item.charges_changed.is_connected(_on_tool_resource_changed):
		tool_item.charges_changed.connect(_on_tool_resource_changed)
	if tool_item.has_signal("durability_changed") and not tool_item.durability_changed.is_connected(_on_tool_resource_changed):
		tool_item.durability_changed.connect(_on_tool_resource_changed)
