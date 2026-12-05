class_name EncyclopediaBook
extends Control

signal closed

const CAROUSEL_SCENE := preload("res://src/presentation/ui/encyclopedia/encyclopedia_carousel.tscn")

@export_file("*.json")
var content_path: String = "res://src/presentation/ui/encyclopedia/content.json"
@export var artwork: EncyclopediaArtwork

@export var left_page: VBoxContainer
@export var right_page: VBoxContainer
@export var _left_scroll: ScrollContainer
@export var _right_scroll: ScrollContainer
@export var _tutorials: OptionButton
@export var _profiles: OptionButton
@export var _close_button: Button
@export var _title: Label
var _catalog: DiseaseDatabase
var _pages: Array = []
var _discoveries: Array[SimulationEnums.DiseaseId] = []
var _configuration_errors: PackedStringArray = []


func _ready() -> void:
	hide()
	_tutorials.item_selected.connect(_choose_page.bind(_tutorials))
	_profiles.item_selected.connect(_choose_page.bind(_profiles))
	_close_button.pressed.connect(close)


func configure(catalog: DiseaseDatabase) -> void:
	_catalog = catalog
	_configuration_errors.clear()
	_pages.clear()
	if not FileAccess.file_exists(content_path):
		_configuration_errors.append("Missing encyclopedia content at " + content_path)
		return
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(content_path)) != OK:
		_configuration_errors.append(
			"%s line %d: %s" % [content_path, parser.get_error_line(), parser.get_error_message()]
		)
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
		_title.text = (
			_catalog.get_disease(int(page.disease_id)).display_name if is_disease else page.title
		)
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
			var carousel := CAROUSEL_SCENE.instantiate() as EncyclopediaCarousel
			section.add_child(carousel)
			carousel.build(block.slides, artwork)


func _page_label(value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#362d22"))
	return label
