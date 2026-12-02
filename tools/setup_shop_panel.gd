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
	var title: Label = _label(header, "Title", "Farm Shop")
	title.add_theme_font_size_override("font_size", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	return EditorInterface.save_scene()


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
