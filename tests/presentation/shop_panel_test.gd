extends SceneTree
## Shop browsing, purchase feedback, and modal input through the saved HUD.

const FIELD_SCENE_PATH := "res://field_prototype.tscn"

const Fixture = preload("res://tests/logic/gameplay_test_fixture.gd")
const QueueDriver = preload("res://tests/logic/queued_action_test_driver.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var field: FieldPrototypePresenter = load(FIELD_SCENE_PATH).instantiate()
	Fixture.prepare(field, true, false)
	root.add_child(field)
	Fixture.start(field)
	await process_frame
	var panel: ShopPanel = field.shop_panel
	_click(field._shop_button)
	await process_frame
	_check(
		panel.visible and panel.item_buttons.get_child_count() == 7,
		"Shop button opens the seven-item catalog"
	)
	_check(panel.balance_label.text.contains("10000"), "Displays the test balance")
	_check(
		(
			field._shop_button.get_theme_stylebox("focus") is StyleBoxEmpty
			and panel.close_button.get_theme_stylebox("focus") is StyleBoxEmpty
		),
		"Shop and Close use borderless focus styling"
	)
	for child: Node in panel.item_buttons.get_children():
		_check((child as Button).icon != null, "Every shop item has a catalog icon")
	var all_crop_art: Array[Texture2D] = [
		field.sugarcane_button.icon, field.rice_button.icon, field.corn_button.icon
	]
	var affected_crop_art: Array[Texture2D] = [field.sugarcane_button.icon, field.rice_button.icon]
	_check(
		_visible_crop_art(panel) == all_crop_art,
		"Fungicide displays all three matching crop button icons"
	)
	_check(
		(
			panel
			. item_purpose
			. text
			. contains(
				"Treats: Rice Blast, Sugarcane Smut, Common Corn Rust, Philippine Downy Mildew, Ear Rot."
			)
		),
		"Fungicide lists all fungal diseases"
	)
	(panel.item_buttons.get_child(1) as Button).pressed.emit()
	_check(
		_visible_crop_art(panel) == affected_crop_art,
		"Bactericide displays just the sugarcane and rice icons"
	)
	_check(
		panel.item_purpose.text.contains("Treats: Leaf Scald, Bacterial Leaf Blight."),
		"Bactericide lists both bacterial diseases"
	)
	(panel.item_buttons.get_child(2) as Button).pressed.emit()
	_check(
		panel.item_purpose.text.contains("Helps prevent: Rice Blast"),
		"Protectant describes prevention"
	)
	(panel.item_buttons.get_child(3) as Button).pressed.emit()
	_check(
		(
			panel.item_purpose.text.contains("Reduces damage from: Rice Blast")
			and panel.item_purpose.text.contains("Ear Rot.")
		),
		"Crop Enhancer describes disease damage reduction"
	)
	(panel.item_buttons.get_child(4) as Button).pressed.emit()
	_check(
		_visible_crop_art(panel) == affected_crop_art,
		"Insecticide displays crops with vector-borne disease"
	)
	_check(
		panel.item_purpose.text.contains("Treats: Red-Striped Soft Scale Insect, Rice Tungro."),
		"Insecticide lists both vector-borne diseases"
	)
	await process_frame
	var scroll := panel.item_buttons.get_parent() as ScrollContainer
	var purchase_rect: Rect2 = panel.purchase_button.get_global_rect()
	_scroll_catalog_to_end(scroll)
	await process_frame
	_check(scroll.scroll_vertical > 0, "Mouse wheel scrolls the catalog")
	_check(
		panel.purchase_button.get_global_rect() == purchase_rect,
		"Checkout stays in place while browsing"
	)
	var fence: Button = panel.item_buttons.get_child(6)
	_click(fence)
	_check(not panel.crop_icons_row.visible, "Fence hides the treatment crop icons")
	_click(panel.increase_button)
	_check(
		panel.item_name.text == "Fence" and panel.total_label.text == "Total: 20 HP",
		"Selection and quantity update total"
	)
	_click(panel.purchase_button)
	var shop: ShopController = field.farming_controller.shop_controller
	_check(
		shop.owned_quantity(&"fence") == 2 and panel.balance_label.text.contains("9980"),
		"Purchase updates stock and displayed balance"
	)
	panel.quantity_field.text = "5000"
	panel.quantity_field.text_changed.emit(panel.quantity_field.text)
	_click(panel.purchase_button)
	_check(
		(
			panel.feedback_label.text.contains("Insufficient")
			and shop.balance() == 9980
			and shop.owned_quantity(&"fence") == 2
		),
		"Unaffordable purchase explains the failure and preserves state"
	)
	_check(
		not field.farming_controller.has_pending_actions(),
		"Shop interactions did not queue a field action"
	)
	_click(panel.close_button)
	_check(not panel.visible, "Close button dismisses the shop")
	field.queue_free()
	await process_frame
	await _check_live_currency()
	await _check_live_currency(true)
	if _failures.is_empty():
		print("SHOP_PANEL_PASS")
		quit(0)
		return
	for failure: String in _failures:
		print("FAIL: %s" % failure)
	quit(1)


func _check_live_currency(use_touch: bool = false) -> void:
	var field: FieldPrototypePresenter = load(FIELD_SCENE_PATH).instantiate()
	Fixture.prepare(field, true, false, true)
	root.add_child(field)
	var game: GameStateManager = field.game_state_manager
	game.score_goal = 219
	Fixture.start(field)
	await process_frame
	var shop: ShopController = field.farming_controller.shop_controller
	var panel: ShopPanel = field.shop_panel
	var target := Vector2i.ZERO
	_check(shop.balance() == 0, "R-6: live checkout starts at zero")
	_check(
		_harvest_corn(field, target, 20.5 / 120.0), "AC_1_1: queue and deliver a fractional harvest"
	)
	_check(
		is_equal_approx(game.total_score, 99.5) and game.harvest_count == 1,
		"AC_1_1: credit the fractional harvest once"
	)

	_activate(field._shop_button, use_touch)
	await process_frame
	_check(
		(
			panel.visible
			and panel.balance_label.text == "Harvest Points: 99"
			and field._score_label.text == "Score: 99 / 219"
		),
		"AC_1_2: the shop and HUD display the same whole points"
	)
	_check(panel.total_label.text == "Total: 50 HP", "Fungicide quote uses the new unit price")
	_activate(panel.increase_button, use_touch)
	_check(panel.total_label.text == "Total: 100 HP", "Two fungicide units cost 100 HP")
	_activate(panel.purchase_button, use_touch)
	_check(
		(
			panel.feedback_label.text.contains("Insufficient")
			and shop.balance() == 99
			and shop.owned_quantity(&"fungicide") == 0
		),
		"A 99-point balance cannot buy two fungicide units"
	)
	_scroll_catalog_to_end(panel.item_buttons.get_parent() as ScrollContainer)
	await process_frame
	_activate(panel.item_buttons.get_child(5) as Button, use_touch)
	_check(panel.total_label.text == "Total: 15 HP", "AC_1_2: show the fertilizer price")
	_activate(panel.item_buttons.get_child(6) as Button, use_touch)
	_check(panel.total_label.text == "Total: 10 HP", "AC_1_2: show the fence price")
	_activate(panel.increase_button, use_touch)
	_check(panel.total_label.text == "Total: 20 HP", "Quantity increases by one per activation")
	_activate(panel.decrease_button, use_touch)
	_check(panel.total_label.text == "Total: 10 HP", "Quantity decreases by one per activation")
	_activate(panel.purchase_button, use_touch)
	_check(
		(
			is_equal_approx(game.total_score, 89.5)
			and shop.owned_quantity(&"fence") == 1
			and panel.balance_label.text == "Harvest Points: 89"
			and field._score_label.text == "Score: 89 / 219"
		),
		"AC_1_3: one fence and one debit reflected in both displays"
	)
	panel.quantity_field.text = "9"
	panel.quantity_field.text_changed.emit(panel.quantity_field.text)
	_activate(panel.purchase_button, use_touch)
	_check(
		(
			panel.feedback_label.text.contains("Insufficient")
			and shop.owned_quantity(&"fence") == 1
			and is_equal_approx(game.total_score, 89.5)
			and field._score_label.text == "Score: 89 / 219"
		),
		"AC_1_4: rounding never makes an unaffordable purchase succeed"
	)
	_check(
		not field.farming_controller.has_pending_actions(),
		"Shop activations do not queue field actions"
	)
	_activate(panel.close_button, use_touch)
	_check(not panel.visible, "Close dismisses the live shop")
	_check(
		(
			not field.farming_controller.undo_action()
			and is_equal_approx(game.total_score, 89.5)
			and shop.owned_quantity(&"fence") == 1
		),
		"Undo cannot reverse a harvest after spending its points"
	)

	_check(_harvest_corn(field, target), "AC_1_5: deliver the second harvest")
	_check(
		game.is_playing() and is_equal_approx(game.total_score, 209.5),
		"AC_1_5: gross harvests would win but spending delays victory"
	)
	_check(_harvest_corn(field, target), "AC_1_5: deliver the third harvest")
	_check(
		(
			game.current_state == GameStateManager.State.VICTORY
			and is_equal_approx(game.total_score, 329.5)
		),
		"AC_1_5: the shared balance crosses the quota"
	)
	_check(
		not shop.purchase(&"fence", 1, 10) and shop.owned_quantity(&"fence") == 1,
		"Checkout is unavailable after victory"
	)
	field._on_play_again_pressed()
	_check(
		shop.balance() == 0 and shop.owned_quantity(&"fence") == 0 and game.harvest_count == 0,
		"R-6: retry resets score and inventory"
	)
	_check(
		_harvest_corn(field, target, 0.875) and game.total_score == 15.0,
		"AC_1_3: earn exactly the fertilizer price"
	)
	_check(
		(
			shop.purchase(&"fertilizer", 1, 15)
			and shop.balance() == 0
			and shop.owned_quantity(&"fertilizer") == 1
		),
		"AC_1_3: live exact-balance checkout"
	)
	field.queue_free()
	await process_frame


func _harvest_corn(
	field: FieldPrototypePresenter, target: Vector2i, quality_loss: float = 0.0
) -> bool:
	var farming: FarmingController = field.farming_controller
	var corn: SimulationEnums.CropType = SimulationEnums.CropType.CORN
	if not farming.try_plant(target, corn):
		return false
	var cell: FieldCellState = farming._grid.get_cell(target)
	cell.growth_elapsed_ticks = farming.crop_database.get_crop(corn).growth_ticks
	cell.yield_quality_loss = quality_loss
	var action := FieldAction.new()
	action.kind = SimulationEnums.FieldActionKind.HARVEST
	action.target = target
	return farming.enqueue_action(action) and QueueDriver.finish(field)


func _visible_crop_art(panel: ShopPanel) -> Array[Texture2D]:
	var textures: Array[Texture2D] = []
	for child: Node in panel.crop_icons_row.get_children():
		var icon := child as TextureRect
		if icon != null and icon.is_visible_in_tree():
			textures.append(icon.texture)
	return textures


func _scroll_catalog_to_end(scroll: ScrollContainer) -> void:
	var point: Vector2 = scroll.get_global_transform_with_canvas() * (scroll.size * 0.5)
	for step: int in range(12):
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.position = point
		wheel.global_position = point
		for pressed: bool in [true, false]:
			wheel.pressed = pressed
			root.push_input(wheel)


func _activate(button: Button, use_touch: bool) -> void:
	if not use_touch:
		_click(button)
		return
	var point: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	for pressed: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = point
		touch.pressed = pressed
		Input.parse_input_event(touch)
		Input.flush_buffered_events()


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
