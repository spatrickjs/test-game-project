class_name EncyclopediaBook
extends Control

signal closed

@export_file("*.json") var content_path: String = "res://src/presentation/ui/encyclopedia/content.json"
@export var artwork: EncyclopediaArtwork

var left_page: VBoxContainer
var right_page: VBoxContainer
var _left_scroll: ScrollContainer
var _right_scroll: ScrollContainer
var _tutorials: OptionButton
var _profiles: OptionButton
var _close_button: Button
var _title: Label
var _catalog: DiseaseDatabase
var _pages: Array = []
var _discoveries: Array[SimulationEnums.DiseaseId] = []
var _configuration_errors: PackedStringArray = []


func _ready() -> void:
	hide()
	_build_book()


func configure(catalog: DiseaseDatabase) -> void:
	_catalog = catalog
	_configuration_errors.clear()
	_pages.clear()
	if not FileAccess.file_exists(content_path):
		_configuration_errors.append("Missing encyclopedia content at " + content_path)
		return
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(content_path)) != OK:
		_configuration_errors.append("%s line %d: %s" % [content_path, parser.get_error_line(), parser.get_error_message()])
		return
	_configuration_errors = EncyclopediaContent.new().validate(parser.data, catalog, artwork)
	if _configuration_errors.is_empty():
		_pages = parser.data.pages


func validate_configuration() -> PackedStringArray:
	return _configuration_errors.duplicate()


func open(discoveries: Array[SimulationEnums.DiseaseId]) -> void:
	if _pages.is_empty():
		return
	_discoveries = discoveries.duplicate()
	_tutorials.clear()
	_profiles.clear()
	_tutorials.add_item("Tutorials", 0)
	_profiles.add_item("Diseases", 0)
	_tutorials.set_item_disabled(0, true)
	_profiles.set_item_disabled(0, true)
	var first_tutorial: String
	for index: int in range(_pages.size()):
		var page: Dictionary = _pages[index]
		if page.kind == "tutorial":
			_tutorials.add_item(page.title, index + 1)
			if first_tutorial.is_empty():
				first_tutorial = page.id
		else:
			var unlocked: bool = _discoveries.has(int(page.disease_id))
			var name_text: String = _catalog.get_disease(int(page.disease_id)).display_name
			_profiles.add_item(name_text if unlocked else "Locked: " + name_text, index + 1)
			_profiles.set_item_disabled(_profiles.item_count - 1, not unlocked)
	select_page(first_tutorial)
	show()
	_close_button.grab_focus()


func close() -> void:
	if visible:
		hide()
		closed.emit()


func select_page(page_id: String) -> bool:
	for index: int in range(_pages.size()):
		var page: Dictionary = _pages[index]
		if page.id != page_id:
			continue
		var is_disease: bool = page.kind == "disease"
		if is_disease and not _discoveries.has(int(page.disease_id)):
			return false
		_title.text = _catalog.get_disease(int(page.disease_id)).display_name if is_disease else page.title
		_tutorials.select(0 if is_disease else _tutorials.get_item_index(index + 1))
		_profiles.select(_profiles.get_item_index(index + 1) if is_disease else 0)
		_render_panel(left_page, page.panels.left)
		_render_panel(right_page, page.panels.right)
		_left_scroll.scroll_vertical = 0
		_right_scroll.scroll_vertical = 0
		return true
	return false


func _choose_page(index: int, navigation: OptionButton) -> void:
	if index > 0:
		select_page(_pages[navigation.get_item_id(index) - 1].id)


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _build_book() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("#16140fc9")
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var binding := PanelContainer.new()
	add_child(binding)
	binding.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	binding.offset_left = 32
	binding.offset_top = 24
	binding.offset_right = -32
	binding.offset_bottom = -24
	binding.add_theme_stylebox_override("panel", _surface(Color("#383427"), 14, 14))
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	binding.add_child(layout)
	var toolbar := HBoxContainer.new()
	layout.add_child(toolbar)
	if artwork != null and artwork.book_cover != null:
		var cover := TextureRect.new()
		cover.texture = artwork.book_cover
		cover.custom_minimum_size = Vector2(44, 44)
		cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		toolbar.add_child(cover)
	_tutorials = _add_navigation(toolbar)
	_profiles = _add_navigation(toolbar)
	_close_button = Button.new()
	_close_button.text = "Close"
	_close_button.custom_minimum_size = Vector2(96, 48)
	_close_button.pressed.connect(close)
	toolbar.add_child(_close_button)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_size_override("font_size", 26)
	layout.add_child(_title)
	var pages := Control.new()
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages.clip_contents = true
	layout.add_child(pages)
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 16)
	var has_page_art: bool = artwork != null and artwork.page_art != null
	if has_page_art:
		var page_art := TextureRect.new()
		page_art.texture = artwork.page_art
		page_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		page_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pages.add_child(page_art)
		page_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# Fit the illustration while cropping its transparent border above and below.
		page_art.anchor_top = -0.04
		page_art.anchor_bottom = 1.15
	pages.add_child(spread)
	spread.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if has_page_art:
		# Keep each scroll area inside its leaf of the open-book illustration.
		spread.anchor_left = 0.09
		spread.anchor_top = 0.06
		spread.anchor_right = 0.9
		spread.anchor_bottom = 0.9
	_left_scroll = _build_panel(spread, Color.TRANSPARENT if has_page_art else Color("#f3e6c8"))
	_right_scroll = _build_panel(spread, Color.TRANSPARENT if has_page_art else Color("#faf0d9"))
	left_page = _left_scroll.get_child(0) as VBoxContainer
	right_page = _right_scroll.get_child(0) as VBoxContainer


func _add_navigation(toolbar: HBoxContainer) -> OptionButton:
	var navigation := OptionButton.new()
	navigation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	navigation.fit_to_longest_item = false
	navigation.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	navigation.custom_minimum_size.y = 48
	navigation.item_selected.connect(_choose_page.bind(navigation))
	toolbar.add_child(navigation)
	return navigation


func _build_panel(spread: HBoxContainer, color: Color) -> ScrollContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _surface(color, 10, 18))
	spread.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.focus_mode = Control.FOCUS_ALL
	panel.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)
	return scroll


func _surface(color: Color, radius: int, padding: int) -> StyleBoxFlat:
	var surface := StyleBoxFlat.new()
	surface.bg_color = color
	surface.set_corner_radius_all(radius)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		surface.set_content_margin(side, padding)
	return surface


func _render_panel(panel: VBoxContainer, blocks: Array) -> void:
	for child: Node in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	for block: Dictionary in blocks:
		var section := VBoxContainer.new()
		section.add_theme_constant_override("separation", 8)
		panel.add_child(section)
		section.add_child(_page_label(block.heading, 22))
		if block.type == "text":
			section.add_child(_page_label(block.body, 19))
		else:
			var carousel := EncyclopediaCarousel.new()
			section.add_child(carousel)
			carousel.build(block.slides, artwork)


func _page_label(value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#362d22"))
	return label
