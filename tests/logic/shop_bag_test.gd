extends SceneTree
## AC-1.6 through AC-1.8. Check the field queue and Tools Bag together.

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
	field.world_view.farmer_agent.set_process(false)
	var farming: FarmingController = field.farming_controller
	var shop: ShopController = farming.shop_controller
	_check(field._bag_buttons.size() == 7, "Bag contains all seven item buttons")
	for button: Button in field._bag_buttons.values():
		_check(button.disabled, "Empty items are disabled")
	var tray: PanelContainer = field._bag_drawer._tray
	var reveal: Control = tray.get_parent() as Control
	var scroll: ScrollContainer = tray.get_child(0) as ScrollContainer
	field._bag_drawer._toggle.pressed.emit()
	await field._bag_drawer._slide.finished
	await process_frame
	var row: HBoxContainer = scroll.get_child(0) as HBoxContainer
	var tool_width: float = field.fence_button.size.x
	var gap: int = row.get_theme_constant("separation")
	_check(is_equal_approx(reveal.size.x, tool_width * 3 + gap * 2) and row.size.x > scroll.size.x, "Tray fits three tools")
	_check(not scroll.get_h_scroll_bar().visible, "No scrollbar is shown")
	var move: Button = field.transfer_button
	_check(move.modulate.a > field.fence_button.modulate.a, "Center tool is brighter than the outer tool")
	var offset: int = scroll.scroll_horizontal
	var start: Vector2 = scroll.get_global_transform_with_canvas() * Vector2(205, 40)
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.position = start
	touch.pressed = true
	root.push_input(touch, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = start - Vector2(100, 0)
	drag.relative = Vector2(-100, 0)
	root.push_input(drag, true)
	touch.position = drag.position
	touch.pressed = false
	root.push_input(touch, true)
	_check(scroll.scroll_horizontal == offset + field._bag_drawer._tool_pitch, "Thumb swipe advances a centered tool")
	_check(not move.button_pressed, "Swiping does not select a tool")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = start
	root.push_input(wheel, true)
	_check(scroll.scroll_horizontal == offset, "Mouse wheel scrolls the compact bag")
	var move_center: Vector2 = move.get_global_transform_with_canvas() * (move.size * 0.5)
	touch.position = move_center
	touch.pressed = true
	root.push_input(touch, true)
	touch.pressed = false
	root.push_input(touch, true)
	_check(move.button_pressed, "A stationary thumb tap still selects the centered tool")
	_check(not farming.has_pending_actions(), "Scrolling does not queue a field action")
	var fence := FieldAction.new()
	fence.kind = SimulationEnums.FieldActionKind.FENCE
	_check(not farming.enqueue_action(fence), "Cannot queue an unowned item")
	_check(shop.purchase(&"fence", 1, 10) and not field.fence_button.disabled, "Purchase enables original Fence button")
	_check(farming.enqueue_action(fence), "Queue the owned fence")
	_check(shop.owned_quantity(&"fence") == 1, "Queuing preserves the owned count")
	var second_fence: FieldAction = fence.copy()
	second_fence.target = Vector2i(1, 0)
	_check(not farming.enqueue_action(second_fence), "One unit cannot reserve two distinct plots")
	_check(farming.undo_action() and shop.owned_quantity(&"fence") == 1, "Undo of a pending action releases the reservation")
	_check(farming.enqueue_action(second_fence), "Released unit can be queued again")
	var queued: FieldAction = farming.get_current_action()
	if queued != null:
		_check(farming.arrive_at_action(queued.id, queued.target), "Fence applies on arrival")
	_check(shop.owned_quantity(&"fence") == 0 and field.fence_button.disabled, "Successful placement consumes the last unit")
	_check(farming.undo_action(), "Completed fence placement can be undone")
	_check(shop.owned_quantity(&"fence") == 1 and not field.fence_button.disabled, "Undo restores the unit and re-enables the button")
	fence.target = Vector2i(-1, 0)
	_check(not farming.enqueue_action(fence) and shop.owned_quantity(&"fence") == 1, "Invalid placement preserves stock")
	field.queue_free()
	await process_frame
	if _failures.is_empty():
		print("SHOP_BAG_PASS")
		quit(0)
		return
	for failure: String in _failures:
		print("FAIL: %s" % failure)
	quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
