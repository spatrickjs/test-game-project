extends SceneTree
## Shop browsing, purchase feedback, and modal input through the saved HUD.

const Fixture = preload("res://tests/logic/gameplay_test_fixture.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var field: FieldPrototypePresenter = load("res://field_prototype.tscn").instantiate()
	Fixture.prepare(field, true, false)
	root.add_child(field)
	Fixture.start(field)
	await process_frame
	var panel: ShopPanel = field.shop_panel
	_click(field._shop_button)
	await process_frame
	_check(panel.visible and panel.item_buttons.get_child_count() == 7, "Shop button opens the seven-item catalog")
	_check(panel.balance_label.text.contains("10000"), "Displays the test balance")
	var fence: Button = panel.item_buttons.get_child(6)
	_click(fence)
	_click(panel.increase_button)
	_check(panel.item_name.text == "Fence" and panel.total_label.text == "Total: 20 HP", "Selection and quantity update total")
	_click(panel.purchase_button)
	var shop: ShopController = field.farming_controller.shop_controller
	_check(shop.owned_quantity(&"fence") == 2 and panel.balance_label.text.contains("9980"), "Purchase updates stock and displayed balance")
	panel.quantity_field.text = "5000"
	panel.quantity_field.text_changed.emit(panel.quantity_field.text)
	_click(panel.purchase_button)
	_check(panel.feedback_label.text.contains("Insufficient") and shop.balance() == 9980 and shop.owned_quantity(&"fence") == 2,
		"Unaffordable purchase explains the failure and preserves state")
	_check(not field.farming_controller.has_pending_actions(), "Shop interactions did not queue a field action")
	_click(panel.close_button)
	_check(not panel.visible, "Close button dismisses the shop")
	field.queue_free()
	await process_frame
	if _failures.is_empty():
		print("SHOP_PANEL_PASS")
		quit(0)
		return
	for failure: String in _failures:
		print("FAIL: %s" % failure)
	quit(1)


func _click(button: Button) -> void:
	var point: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
