class_name EncyclopediaCarousel
extends VBoxContainer

var _slides: Array
var _artwork: EncyclopediaArtwork
var _image: TextureRect
var _label: Label
var _index: int = 0


func build(slides: Array, artwork: EncyclopediaArtwork) -> void:
	_slides = slides
	_artwork = artwork
	_image = TextureRect.new()
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.custom_minimum_size.y = 280
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_image)
	var controls := HBoxContainer.new()
	add_child(controls)
	_add_button(controls, "Previous", -1)
	_label = Label.new()
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_color_override("font_color", Color("#362d22"))
	controls.add_child(_label)
	_add_button(controls, "Next", 1)
	_move(0)


func _add_button(controls: HBoxContainer, title: String, step: int) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 44
	button.disabled = _slides.size() <= 1
	button.pressed.connect(_move.bind(step))
	controls.add_child(button)


func _move(step: int) -> void:
	_index = posmod(_index + step, _slides.size())
	var slide: Dictionary = _slides[_index]
	_image.texture = _artwork.make_stage_image(slide.image)
	_label.text = "%s (%d/%d)" % [slide.label, _index + 1, _slides.size()]
