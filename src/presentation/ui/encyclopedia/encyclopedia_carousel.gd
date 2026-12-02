class_name EncyclopediaCarousel
extends VBoxContainer

@export var _image: TextureRect
@export var _label: Label
@export var _previous: Button
@export var _next: Button

var _slides: Array
var _artwork: EncyclopediaArtwork
var _index: int = 0


func build(slides: Array, artwork: EncyclopediaArtwork) -> void:
	_slides = slides
	_artwork = artwork
	_index = 0
	_previous.disabled = _slides.size() <= 1
	_next.disabled = _slides.size() <= 1
	_move(0)


func _ready() -> void:
	_previous.pressed.connect(_move.bind(-1))
	_next.pressed.connect(_move.bind(1))


func _move(step: int) -> void:
	_index = posmod(_index + step, _slides.size())
	var slide: Dictionary = _slides[_index]
	_image.texture = _artwork.make_stage_image(slide.image)
	_label.text = "%s (%d/%d)" % [slide.label, _index + 1, _slides.size()]
