extends CanvasLayer
## 两条结局独立呈现；背景纹理可按阶段替换，点击补全或推进台词。

signal finished
signal line_shown(speaker: String, words: String)
@export var background_textures: Dictionary[String, Texture2D] = {}
var ending := "genius"
var text_speed := 1.0
var entries: Array
var index := 0
var _root: Control
var _background: Control
var _line: Label
var _speaker: Label
var _panel: Panel
var _elapsed := 0.0
var _locked := true
var _stage := ""

func _ready() -> void:
	layer = 100
	entries = JSON.parse_string(FileAccess.get_file_as_string("res://screens/story/resources/endings.json"))[ending]
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_background = Control.new()
	_root.add_child(_background)
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = Panel.new()
	_root.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_top = -280
	_speaker = Label.new()
	_panel.add_child(_speaker)
	_speaker.position = Vector2(32, 12)
	_speaker.add_theme_font_size_override("font_size", 41)
	_line = Label.new()
	_panel.add_child(_line)
	_line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_line.offset_left = 40
	_line.offset_right = -40
	_line.offset_top = 65
	_line.offset_bottom = -20
	_line.add_theme_font_size_override("font_size", 45)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if ending == "ordinary":
		_panel.hide()
		for color in [Color("c3c4b8"), Color("8b969f"), Color("bcb19b")]:
			_show_background("exam")
			_background.modulate = color
			await get_tree().create_timer(0.25).timeout
		_background.modulate = Color.WHITE
		_panel.show()
	_locked = false
	_show_entry()

func _process(delta: float) -> void:
	if _locked or _line.visible_characters < 0:
		return
	_elapsed += delta * text_speed
	var count := int(_elapsed / 0.04)
	if count > 0:
		_elapsed -= count * 0.04
		_line.visible_characters = mini(_line.visible_characters + count, _line.get_total_character_count())

func _input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if _locked:
		return
	get_viewport().set_input_as_handled()
	if _line.visible_characters >= 0 and _line.visible_characters < _line.get_total_character_count():
		_line.visible_characters = -1
		return
	index += 1
	if index >= entries.size():
		_show_end()
	else:
		_show_entry()

func _show_entry() -> void:
	var entry: Dictionary = entries[index]
	if _stage != entry.background:
		_show_background(entry.background)
	_speaker.text = entry.speaker
	_line.text = entry.text
	_line.visible_characters = 0
	_elapsed = 0.0
	line_shown.emit(entry.speaker, entry.text)

func _show_background(stage: String) -> void:
	_stage = stage
	for child in _background.get_children():
		_background.remove_child(child)
		child.queue_free()
	var texture: Texture2D = background_textures.get(stage)
	if texture == null:
		var ending_backgrounds := {
			"campus": "res://screens/story/art/ending_university.png",
			"office": "res://screens/story/art/ending_company.png",
			"rally": "res://screens/story/art/ending_rally.png",
			"hall": "res://screens/story/art/ending_hall.png",
		}
		var background_path: String = ending_backgrounds.get(stage, "")
		if not background_path.is_empty():
			texture = load(background_path) as Texture2D
	if stage == "pool" and texture == null:
		texture = load("res://screens/story/art/ending_pool.jpg")
	if texture != null:
		var image := TextureRect.new()
		image.texture = texture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_background.add_child(image)
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return
	var sky := ColorRect.new()
	sky.color = Color.BLACK if stage == "black" else Color("829ba4")
	_background.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if stage == "black":
		return
	# 用建筑和地面轮廓表达场景，后续通过 background_textures 换图。
	for column in range(5):
		var building := ColorRect.new()
		building.color = Color("434c59") if stage in ["office", "hall"] else Color("c4bdad")
		_background.add_child(building)
		building.anchor_left = column * 0.22
		building.anchor_right = column * 0.22 + 0.16
		building.anchor_top = 0.2 + (column % 2) * 0.08
		building.anchor_bottom = 0.72
	var ground := ColorRect.new()
	ground.color = Color("66785c") if stage == "campus" else Color("827467")
	_background.add_child(ground)
	ground.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	ground.anchor_top = 0.72

func _show_end() -> void:
	_locked = true
	_panel.hide()
	_show_background("black")
	var title := Label.new()
	title.text = "END\n" + ("天才" if ending == "genius" else "普通人")
	title.add_theme_font_size_override("font_size", 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_root.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := Button.new()
	back.text = "返回开始界面"
	back.add_theme_font_size_override("font_size", 30)
	_root.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	back.offset_left = -150
	back.offset_right = 150
	back.offset_top = -140
	back.offset_bottom = -70
	back.pressed.connect(func(): finished.emit())
