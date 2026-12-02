class_name ShopPanel
extends ColorRect

signal close_requested

@export var balance_label: Label
@export var item_buttons: VBoxContainer
@export var item_name: Label
@export var item_purpose: Label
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


func validate_configuration() -> PackedStringArray:
	for control: Control in [balance_label, item_buttons, item_name, item_purpose, feedback_label,
			total_label, quantity_field, decrease_button, increase_button, purchase_button, close_button]:
		if control == null:
			return PackedStringArray(["Assign all Shop Panel controls in the Inspector."])
	return PackedStringArray()


func configure(catalog: ShopCatalog, shop: ShopController) -> void:
	_shop = shop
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
	item_purpose.text = "%s\n\nUnit price: %d harvest points" % [item.purpose, item.unit_price]
	quantity_field.text = "1"
	_on_quantity_changed(quantity_field.text)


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
	balance_label.text = "Harvest points: %d" % available if available >= 0 else "Harvest points unavailable"


func _refresh() -> void:
	refresh_balance()
	var quantity: int = _quantity()
	_displayed_total = _shop.purchase_total(_selection.item_id, quantity) if _selection != null else -1
	total_label.text = "Total: %d HP" % _displayed_total if _displayed_total >= 0 else "Total: —"
	decrease_button.disabled = _selection == null or quantity <= 1
	increase_button.disabled = _selection == null or quantity == ShopController.MAX_AMOUNT
	purchase_button.disabled = _displayed_total < 0


func _purchase() -> void:
	if _selection == null or _displayed_total < 0:
		return
	var quantity: int = _quantity()
	if _shop.purchase(_selection.item_id, quantity, _displayed_total):
		feedback_label.text = "Added %d × %s to the Tools Bag." % [quantity, _selection.display_name]
	else:
		feedback_label.text = _shop.last_error
	_refresh()
