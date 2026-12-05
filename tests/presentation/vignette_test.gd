extends SceneTree
## Acceptance coverage for features/vignette.feature.
var _failures: PackedStringArray = PackedStringArray()
var _clicks: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var overlay: CanvasLayer = preload("res://src/presentation/world/vignette_overlay.gd").new()
	overlay.configure(0.35, 0.55, 0.65, Color.BLACK, Vector2(0.5, 0.5))
	_check(overlay.layer == 0, "Vignette sits below default HUD canvas layer 1")
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	root.add_child(viewport)
	var button: Button = Button.new()
	button.position = Vector2(20, 20)
	button.size = Vector2(100, 60)
	button.pressed.connect(func() -> void: _clicks += 1)
	viewport.add_child(button)
	viewport.add_child(overlay)
	await process_frame
	var edges: ColorRect = overlay.get_node("Edges") as ColorRect
	_check(edges.size.is_equal_approx(Vector2(1280, 720)), "Vignette covers landscape viewport")
	viewport.size = Vector2i(720, 1280)
	await process_frame
	_check(edges.size.is_equal_approx(Vector2(720, 1280)), "Vignette follows portrait resize")
	_check(edges.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Overlay ignores pointer input")
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = Vector2(50, 40)
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	viewport.push_input(event, true)
	event = event.duplicate() as InputEventMouseButton
	event.pressed = false
	viewport.push_input(event, true)
	_check(_clicks == 1, "Underlying button receives click through overlay")
	var effect: ShaderMaterial = edges.material as ShaderMaterial
	_check(effect != null and effect.shader != null, "Vignette has shader material")
	if effect != null:
		effect.set_shader_parameter("strength", 0.0)
		_check(
			is_zero_approx(float(effect.get_shader_parameter("strength"))),
			"Strength can be disabled"
		)
	viewport.free()
	await process_frame
	_finish()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _finish() -> void:
	for failure: String in _failures:
		print("FAIL: " + failure)
	if _failures.is_empty():
		print("VIGNETTE_TEST_PASS")
	quit(0 if _failures.is_empty() else 1)
