class_name EncyclopediaArtwork
extends Resource
## Keys remain the authored JSON paths when replacing textures in the Inspector.

@export var book_cover: Texture2D
@export var page_art: Texture2D
@export var stage_textures: Dictionary[String, Texture2D] = {}


func make_stage_image(path: String) -> Texture2D:
	var texture: Texture2D = stage_textures.get(path)
	if texture == null:
		return null
	# The original field sprites are eleven-frame horizontal strips.
	if texture.get_size() == Vector2(2376, 320):
		var frame := AtlasTexture.new()
		frame.atlas = texture
		frame.region = Rect2(0, 0, 216, 320)
		return frame
	return texture
