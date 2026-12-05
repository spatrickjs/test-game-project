class_name ShopPanel
extends ColorRect

signal close_requested

const ITEM_ICONS: Dictionary[StringName, Texture2D] = {
	&"fungicide": preload("res://assets/art/buttons/fungicide_button.png"),
	&"bactericide": preload("res://assets/art/buttons/bactericide_button.png"),
	&"protectant": preload("res://assets/art/buttons/protectant_button.png"),
	&"enhancer": preload("res://assets/art/buttons/crop_enhancer_button.png"),
	&"insecticide": preload("res://assets/art/buttons/insecticide_button.png"),
	&"fertilizer": preload("res://assets/art/buttons/fertilizer.png"),
	&"fence": preload("res://assets/art/buttons/fence_button.png"),
}

@export var balance_label: Label
@export var item_buttons: VBoxContainer
@export var item_name: Label
@export var item_purpose: Label
@export var details_scroll: ScrollContainer
@export var crop_icons_row: HBoxContainer
@export var feedback_label: Label
@export var total_label: Label
@export var quantity_field: LineEdit
@export var decrease_button: Button
@export var increase_button: Button
@export var purchase_button: Button
@export var close_button: Button

var _shop: ShopController
var _selection: ShopItemData
var _displayed_total: int = -1
var _buttons: ButtonGroup = ButtonGroup.new()
var _treatments: TreatmentController
var _crop_icons: Dictionary[SimulationEnums.CropType, TextureRect] = {}


func validate_configuration() -> PackedStringArray:
	for control: Control in [
		balance_label,
		item_buttons,
		item_name,
		item_purpose,
		details_scroll,
		crop_icons_row,
		feedback_label,
		total_label,
		quantity_field,
		decrease_button,
		increase_button,
		purchase_button,
		close_button
	]:
		if control == null:
			return PackedStringArray(["Assign all Shop Panel controls in the Inspector."])
	return PackedStringArray()


func configure(
	catalog: ShopCatalog,
	shop: ShopController,
	treatments: TreatmentController,
	crops: CropDatabase,
	crop_art: Dictionary[SimulationEnums.CropType, Texture2D]
) -> void:
	_shop = shop
	_treatments = treatments
	for crop_type: SimulationEnums.CropType in crop_art:
		var crop: CropData = crops.get_crop(crop_type) if crops != null else null
		var texture: Texture2D = crop_art[crop_type]
		if crop == null or texture == null:
			continue
		var icon := TextureRect.new()
		icon.texture = texture
		icon.custom_minimum_size = Vector2(42, 42)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.tooltip_text = crop.display_name
		icon.mouse_filter = Control.MOUSE_FILTER_PASS
		crop_icons_row.add_child(icon)
		_crop_icons[crop_type] = icon
	close_button.pressed.connect(func() -> void: close_requested.emit())
	decrease_button.pressed.connect(_adjust_quantity.bind(-1))
	increase_button.pressed.connect(_adjust_quantity.bind(1))
	quantity_field.text_changed.connect(_on_quantity_changed)
	purchase_button.pressed.connect(_purchase)
	for item: ShopItemData in catalog.items:
		if item == null:
			continue
		var button := Button.new()
		button.text = "%s  (%d HP)" % [item.display_name, item.unit_price]
		button.icon = ITEM_ICONS.get(item.item_id)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 40)
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.custom_minimum_size.y = 44
		button.toggle_mode = true
		button.button_group = _buttons
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_select_item.bind(item))
		item_buttons.add_child(button)
		if _selection == null:
			_select_item(item)
			button.set_pressed_no_signal(true)


func open() -> void:
	feedback_label.text = ""
	_refresh()
	show()
	close_button.grab_focus()


func _select_item(item: ShopItemData) -> void:
	_selection = item
	item_name.text = item.display_name
	var treatment_id: StringName = TreatmentController.kind_to_treatment_id(item.action_kind)
	var description: String = item.purpose
	var disease_names: PackedStringArray = []
	for disease: DiseaseData in _treatments.get_applicable_diseases(treatment_id):
		disease_names.append(
			disease.display_name.trim_suffix(" (draft)").trim_suffix(" (playtest)")
		)
	if not disease_names.is_empty():
		var caption := "Treats"
		match item.action_kind:
			SimulationEnums.FieldActionKind.APPLY_PROTECTANT:
				caption = "Helps prevent"
			SimulationEnums.FieldActionKind.APPLY_ENHANCER:
				caption = "Reduces damage from"
		description += "\n\n%s: %s." % [caption, ", ".join(disease_names)]
	item_purpose.text = "%s\n\nUnit price: %d harvest points" % [description, item.unit_price]
	details_scroll.scroll_vertical = 0
	_update_crop_icons(treatment_id)
	quantity_field.text = "1"
	_on_quantity_changed(quantity_field.text)


func _update_crop_icons(treatment_id: StringName) -> void:
	var has_matching_crop := false
	for crop_type: SimulationEnums.CropType in _crop_icons:
		var applies: bool = _treatments.can_treat_crop(treatment_id, crop_type)
		_crop_icons[crop_type].visible = applies
		has_matching_crop = has_matching_crop or applies
	crop_icons_row.visible = has_matching_crop


func _quantity() -> int:
	var raw: String = quantity_field.text.strip_edges()
	if not raw.is_valid_int():
		return 0
	var quantity: int = raw.to_int()
	return quantity if quantity > 0 and str(quantity) == raw else 0


func _adjust_quantity(step: int) -> void:
	var quantity: int = _quantity()
	if step > 0 and quantity == ShopController.MAX_AMOUNT:
		return
	quantity_field.text = str(maxi(1, quantity + step))
	_on_quantity_changed(quantity_field.text)


func _on_quantity_changed(_value: String) -> void:
	feedback_label.text = ""
	_refresh()


func refresh_balance() -> void:
	if _shop == null:
		return
	var available: int = _shop.balance()
	balance_label.text = (
		"Harvest Points: %d" % available if available >= 0 else "Harvest Points: unavailable"
	)


func _refresh() -> void:
	refresh_balance()
	var quantity: int = _quantity()
	_displayed_total = (
		_shop.purchase_total(_selection.item_id, quantity) if _selection != null else -1
	)
	total_label.text = "Total: %d HP" % _displayed_total if _displayed_total >= 0 else "Total: —"
	decrease_button.disabled = _selection == null or quantity <= 1
	increase_button.disabled = _selection == null or quantity == ShopController.MAX_AMOUNT
	purchase_button.disabled = _displayed_total < 0


func _purchase() -> void:
	if _selection == null or _displayed_total < 0:
		return
	var quantity: int = _quantity()
	if _shop.purchase(_selection.item_id, quantity, _displayed_total):
		feedback_label.text = (
			"Added %d × %s to the Tools Bag." % [quantity, _selection.display_name]
		)
	else:
		feedback_label.text = _shop.last_error
	_refresh()
