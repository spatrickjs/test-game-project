class_name EncyclopediaContent
extends RefCounted


func validate(
	data: Variant, catalog: DiseaseDatabase, artwork: EncyclopediaArtwork
) -> PackedStringArray:
	if catalog == null or artwork == null:
		return PackedStringArray(["Assign the disease catalog and encyclopedia artwork."])
	if not data is Dictionary or data.get("schema_version") != 1:
		return PackedStringArray(["schema_version must be 1."])
	if not data.get("pages") is Array or data.pages.is_empty():
		return PackedStringArray(["pages must be a nonempty array."])
	var errors: PackedStringArray = []
	var ids: Dictionary[String, bool] = {}
	var diseases: Dictionary[int, bool] = {}
	var tutorial_count: int = 0
	for index: int in range(data.pages.size()):
		var page: Variant = data.pages[index]
		var location: String = "pages[%d]" % index
		if not page is Dictionary or not _has_text(page, "id") or not _has_text(page, "title"):
			errors.append(location + " requires a text id and title.")
			continue
		if ids.has(page.id):
			errors.append(location + ".id is duplicated: " + page.id)
		ids[page.id] = true
		var kind: Variant = page.get("kind")
		if kind == "disease":
			var disease_id: Variant = page.get("disease_id")
			if (
				not (disease_id is int or disease_id is float)
				or disease_id != int(disease_id)
				or not SimulationEnums.DiseaseId.values().has(int(disease_id))
			):
				errors.append(location + ".disease_id is invalid.")
			elif catalog.get_disease(int(disease_id)) == null or diseases.has(int(disease_id)):
				errors.append(location + ".disease_id is duplicated or absent from the catalog.")
			else:
				diseases[int(disease_id)] = true
		elif kind == "tutorial":
			tutorial_count += 1
			if page.has("disease_id"):
				errors.append(location + ".disease_id belongs on disease pages.")
		else:
			errors.append(location + ".kind must be tutorial or disease.")
		if not page.get("panels") is Dictionary:
			errors.append(location + ".panels must be an object.")
			continue
		var has_carousel: bool = false
		for side: String in ["left", "right"]:
			var blocks: Variant = page.panels.get(side)
			if not blocks is Array:
				errors.append(location + ".panels." + side + " must be an array.")
				continue
			for block_index: int in range(blocks.size()):
				var block: Variant = blocks[block_index]
				var block_path: String = "%s.panels.%s[%d]" % [location, side, block_index]
				_validate_block(block, block_path, artwork, errors)
				if block is Dictionary and block.get("type") == "stage_carousel":
					has_carousel = true
		if kind == "disease" and not has_carousel:
			errors.append(location + " needs a crop stage carousel.")
	if tutorial_count == 0:
		errors.append("pages must include a tutorial.")
	for disease: DiseaseData in catalog.diseases:
		if disease != null and not diseases.has(disease.disease_id):
			errors.append("Missing catalog profile: " + disease.display_name)
	return errors


func _validate_block(
	block: Variant, location: String, artwork: EncyclopediaArtwork, errors: PackedStringArray
) -> void:
	if not block is Dictionary or not _has_text(block, "heading"):
		errors.append(location + ".heading must be text.")
		return
	match block.get("type"):
		"text":
			if not _has_text(block, "body"):
				errors.append(location + ".body must be text.")
		"stage_carousel":
			var slides: Variant = block.get("slides")
			if not slides is Array or slides.is_empty():
				errors.append(location + ".slides must be a nonempty array.")
				return
			for index: int in range(slides.size()):
				var slide: Variant = slides[index]
				var slide_path: String = "%s.slides[%d]" % [location, index]
				if (
					not slide is Dictionary
					or not _has_text(slide, "label")
					or not _has_text(slide, "image")
				):
					errors.append(slide_path + " requires a text label and image path.")
				elif (
					not slide.image.begins_with("res://")
					or artwork.stage_textures.get(slide.image) == null
				):
					errors.append(slide_path + ".image has no assigned texture: " + slide.image)
		_:
			errors.append(location + ".type is unsupported.")


func _has_text(record: Dictionary, key: String) -> bool:
	return record.get(key) is String and not record[key].strip_edges().is_empty()
