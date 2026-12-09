extends CanvasLayer
## 结局前景界面；背景切换与台词顺序由 Dialogic 时间线编排。

signal finished
signal line_shown(speaker: String, words: String)
var ending := "genius"
var text_speed := 1.0
var entries: Array
var index := 0
var _root: Control
var _portrait: TextureRect
var _line: Label
var _speaker: Label
var _panel: Panel
var _elapsed := 0.0
var _locked := true

func _ready() -> void:
	layer = 100
	entries = JSON.parse_string(FileAccess.get_file_as_string("res://screens/story/resources/endings.json"))[ending]
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_portrait)
	_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait.anchor_left = 0.66
	_portrait.anchor_top = 0.04
	_portrait.offset_right = -24
	_portrait.offset_top = 0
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
	Dialogic.signal_event.connect(_on_dialogic_signal)
	Dialogic.start("res://screens/story/timelines/ending_%s.dtl" % ending)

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
	# 时间线停在 wait_input；点击只请求继续，由后续背景和信号事件决定显示内容。
	Dialogic.Inputs.handle_input()

func _on_dialogic_signal(argument: Variant) -> void:
	var event := str(argument)
	if event.begins_with("ending_line|"):
		index = int(event.get_slice("|", 1))
		_locked = false
		_show_entry()
	elif event == "ending_hide":
		_locked = true
		_panel.hide()
		_portrait.hide()
	elif event == "ending_complete":
		_show_end()

func _show_entry() -> void:
	var entry: Dictionary = entries[index]
	_show_portrait(entry.get("portrait", ""))
	_panel.show()
	_speaker.text = entry.speaker
	_line.text = entry.text
	_line.visible_characters = 0
	_elapsed = 0.0
	line_shown.emit(entry.speaker, entry.text)

func _show_portrait(stage: String) -> void:
	var portrait_paths := {
		"protagonist_future": "res://screens/story/art/endings/protagonist_future.png",
		"protagonist_final": "res://screens/story/art/endings/protagonist_final.png",
	}
	var portrait_path: String = portrait_paths.get(stage, "")
	_portrait.texture = load(portrait_path) as Texture2D if not portrait_path.is_empty() else null
	_portrait.visible = _portrait.texture != null

func _show_end() -> void:
	_locked = true
	_panel.hide()
	_portrait.hide()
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
