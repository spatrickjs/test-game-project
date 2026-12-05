@tool
extends EditorScript

const FIELD_SCENE: String = "res://field_prototype.tscn"
const PanelScript: Script = preload("res://src/presentation/ui/shop_panel.gd")


func _run() -> void:
	await run_setup()


func run_setup() -> int:
	var tree: SceneTree = EditorInterface.get_base_control().get_tree()
	await tree.process_frame
	while EditorInterface.get_resource_filesystem().is_scanning():
		await tree.process_frame
	EditorInterface.open_scene_from_path(FIELD_SCENE)
	for frame: int in range(5):
		await tree.process_frame
	var field: Node = EditorInterface.get_edited_scene_root()
	if field == null or field.scene_file_path != FIELD_SCENE:
		push_error("Could not open the field scene.")
		return 1
	if field.get("shop_panel") != null:
		return 0
	var shop_button: Button = field.get_node("HUD/ShopButton")
	shop_button.tooltip_text = "Shop"
	var layer := CanvasLayer.new()
	layer.name = "ShopLayer"
	layer.layer = 8
	field.add_child(layer)
	layer.owner = field
	var shop: ShopPanel = PanelScript.new()
	shop.name = "ShopPanel"
	shop.color = Color(0.06, 0.07, 0.05, 0.68)
	layer.add_child(shop)
	shop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shop.hide()
	var center := CenterContainer.new()
	center.name = "Center"
	shop.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size.x = 710
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.name = "Margin"
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var content := VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)
	var header := HBoxContainer.new()
	header.name = "Header"
	content.add_child(header)
	shop.close_button = _button(header, "Close", "Close")
	shop.balance_label = _label(content, "Balance")
	var items := HBoxContainer.new()
	items.name = "Items"
	items.add_theme_constant_override("separation", 20)
	content.add_child(items)
	shop.item_buttons = VBoxContainer.new()
	shop.item_buttons.name = "Catalog"
	shop.item_buttons.custom_minimum_size = Vector2(278, 332)
	items.add_child(shop.item_buttons)
	var details := VBoxContainer.new()
	details.name = "Details"
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items.add_child(details)
	shop.item_name = _label(details, "ItemName")
	shop.item_name.add_theme_font_size_override("font_size", 22)
	shop.item_purpose = _label(details, "Purpose")
	shop.item_purpose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop.feedback_label = _label(content, "Feedback")
	var footer := HBoxContainer.new()
	footer.name = "Footer"
	footer.add_theme_constant_override("separation", 8)
	content.add_child(footer)
	shop.total_label = _label(footer, "Total")
	shop.total_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(footer, "QuantityLabel", "Quantity")
	shop.decrease_button = _button(footer, "Decrease", "−")
	shop.quantity_field = LineEdit.new()
	shop.quantity_field.name = "Quantity"
	shop.quantity_field.text = "1"
	shop.quantity_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop.quantity_field.max_length = 19
	shop.quantity_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	shop.quantity_field.custom_minimum_size.x = 76
	footer.add_child(shop.quantity_field)
	shop.increase_button = _button(footer, "Increase", "+")
	shop.purchase_button = _button(footer, "Purchase", "Purchase")
	shop.purchase_button.custom_minimum_size.x = 104
	_set_owner(shop, field)
	field.set("shop_panel", shop)
	_style_panel(shop, field)
	_style_controls(shop, field)
	_fit_panel(shop, field)
	_add_details_scroll(shop, field)
	_style_header(shop, field)
	return EditorInterface.save_scene()


func _style_panel(shop: ShopPanel, field: Node) -> void:
	var panel: PanelContainer = shop.get_node("Center/Panel")
	var art := StyleBoxTexture.new()
	art.texture = load("res://assets/art/background/store_panel.png") as Texture2D
	panel.add_theme_stylebox_override("panel", art)
	var margin: MarginContainer = panel.get_node("Margin")
	var content: VBoxContainer = margin.get_node("Content")
	content.add_theme_constant_override("separation", 8)
	var theme := Theme.new()
	theme.set_color("font_color", "Label", Color("#30291b"))
	content.theme = theme
	shop.feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var items := shop.item_buttons.get_parent() as HBoxContainer
	items.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.name = "CatalogScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	items.add_child(scroll)
	items.move_child(scroll, shop.item_buttons.get_index())
	scroll.owner = field
	shop.item_buttons.reparent(scroll, false)
	shop.item_buttons.owner = field
	shop.item_buttons.custom_minimum_size = Vector2.ZERO
	shop.item_buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _fit_panel(shop: ShopPanel, field: Node) -> void:
	var panel: PanelContainer = shop.get_node("Center/Panel")
	panel.custom_minimum_size = Vector2(816, 610)
	var margin: MarginContainer = panel.get_node("Margin")
	margin.add_theme_constant_override("margin_left", 61)
	margin.add_theme_constant_override("margin_right", 61)
	margin.add_theme_constant_override("margin_bottom", 57)
	var scroll := shop.item_buttons.get_parent() as ScrollContainer
	scroll.custom_minimum_size.x = 290
	var row := HBoxContainer.new()
	row.name = "CropIcons"
	row.visible = false
	shop.item_purpose.get_parent().add_child(row)
	_label(row, "Caption", "Applies to")
	_set_owner(row, field)
	shop.crop_icons_row = row


func _add_details_scroll(shop: ShopPanel, field: Node) -> void:
	var details := shop.item_purpose.get_parent() as VBoxContainer
	var items := details.get_parent() as HBoxContainer
	var scroll := ScrollContainer.new()
	scroll.name = "DetailsScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	items.add_child(scroll)
	details.reparent(scroll, false)
	_set_owner(scroll, field)
	shop.details_scroll = scroll


func _style_header(shop: ShopPanel, field: Node) -> void:
	var margin: MarginContainer = shop.get_node("Center/Panel/Margin")
	margin.add_theme_constant_override("margin_top", 126)
	var header := shop.close_button.get_parent() as HBoxContainer
	header.custom_minimum_size.y = 82
	var score_panel: PanelContainer = field.get_node("HUD/Panel")
	var balance_panel := PanelContainer.new()
	balance_panel.name = "BalancePanel"
	balance_panel.custom_minimum_size = Vector2(220, 82)
	balance_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	balance_panel.add_theme_stylebox_override("panel", score_panel.get_theme_stylebox("panel"))
	header.add_child(balance_panel)
	header.move_child(balance_panel, 0)
	shop.balance_label.reparent(balance_panel, false)
	shop.balance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop.balance_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shop.balance_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var spacer := Control.new()
	spacer.name = "Spacer"
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	header.move_child(spacer, 1)
	shop.close_button.custom_minimum_size = Vector2(64, 64)
	shop.close_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_set_owner(header, field)


func _style_controls(shop: ShopPanel, field: Node) -> void:
	var pause_title: Label = field.get_node(
		"PauseLayer/PauseMenu/CenterContainer/Panel/Margin/VBox/TitleLabel"
	)
	var font: Font = pause_title.get_theme_font("font")
	var content: VBoxContainer = shop.get_node("Center/Panel/Margin/Content")
	for control_type: String in ["Label", "Button", "LineEdit"]:
		content.theme.set_font("font", control_type, font)
	_apply_button_art(
		shop.close_button, preload("res://assets/art/buttons/x_button.png"), Vector2(48, 48)
	)
	_apply_button_art(
		shop.purchase_button,
		preload("res://assets/art/buttons/purchase_button.png"),
		Vector2(162, 48)
	)


func _apply_button_art(button: Button, texture: Texture2D, minimum_size: Vector2) -> void:
	button.tooltip_text = button.text
	button.text = ""
	button.custom_minimum_size = minimum_size
	var state_colors: Dictionary[String, Color] = {
		"normal": Color.WHITE,
		"hover": Color(1.1, 1.1, 1.1),
		"pressed": Color(0.82, 0.82, 0.82),
		"disabled": Color(0.65, 0.65, 0.65, 0.75),
	}
	for state: String in state_colors:
		var art := StyleBoxTexture.new()
		art.texture = texture
		art.modulate_color = state_colors[state]
		button.add_theme_stylebox_override(state, art)


func _label(parent: Control, node_name: String, caption: String = "") -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = caption
	parent.add_child(label)
	return label


func _button(parent: Control, node_name: String, caption: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = caption
	button.custom_minimum_size = Vector2(44, 44)
	parent.add_child(button)
	return button


func _set_owner(node: Node, scene: Node) -> void:
	node.owner = scene
	for child: Node in node.get_children():
		_set_owner(child, scene)
