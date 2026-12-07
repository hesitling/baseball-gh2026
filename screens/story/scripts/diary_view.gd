extends CanvasLayer
## 日记阅读器独立管理翻页和关闭，不依赖剧情框架。

signal closed
signal interruption_requested
signal interruption_advanced
@export var background_texture: Texture2D = preload("res://screens/story/art/diary_open.png")

var page_index := 0
var pages: Array = []
var unlocked_updates := 0
var open_latest := false
var animate_progress_two := false
var bottom_margin := 330.0
var text_speed := 1.0
var _paper: ColorRect
var _close_button: Button
var _navigation: HBoxContainer
var _reveal_elapsed := 0.0
var _reveal_stage := 0
var _first_part := ""
var _second_part := ""
var _page_image: TextureRect
var _note_waiting := false
var _title: Label
var _body: Label
var _counter: Label
var _notice: Label
var _scroll: ScrollContainer
var _notice_tween: Tween

func _ready() -> void:
	layer = 100
	pages = JSON.parse_string(FileAccess.get_file_as_string("res://screens/story/resources/diary_chapter_one.json"))
	var updates: Array = JSON.parse_string(FileAccess.get_file_as_string("res://screens/story/resources/diary_updates.json"))
	for index in range(mini(unlocked_updates, updates.size())):
		pages.append(updates[index])
	if open_latest:
		page_index = pages.size() - 1
	var surface := Control.new()
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.gui_input.connect(_surface_input)
	var paper := ColorRect.new()
	_paper = paper
	paper.color = Color.TRANSPARENT
	surface.add_child(paper)
	surface.resized.connect(_layout_window)
	_layout_window()
	if background_texture != null:
		var background := TextureRect.new()
		background.texture = background_texture
		background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		background.stretch_mode = TextureRect.STRETCH_SCALE
		paper.add_child(background)
		background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	paper.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 20)
	margin.add_child(layout)
	var close_button := Button.new()
	_close_button = close_button
	close_button.text = "合上日记本"
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	close_button.add_theme_font_size_override("font_size", 28)
	close_button.pressed.connect(_close)
	layout.add_child(close_button)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(_scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 24)
	_scroll.add_child(content)
	_title = _make_label(36)
	content.add_child(_title)
	_body = _make_label(30)
	_body.add_theme_constant_override("line_spacing", 12)
	content.add_child(_body)
	_page_image = TextureRect.new()
	_page_image.custom_minimum_size = Vector2(0, 220)
	_page_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_page_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_page_image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_page_image)
	_notice = _make_label(26)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.custom_minimum_size.y = 40
	layout.add_child(_notice)
	var navigation := HBoxContainer.new()
	_navigation = navigation
	layout.add_child(navigation)
	var previous := Button.new()
	previous.text = "上一页"
	previous.add_theme_font_size_override("font_size", 28)
	previous.pressed.connect(_turn_page.bind(-1))
	navigation.add_child(previous)
	_counter = _make_label(26)
	_counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	navigation.add_child(_counter)
	var next := Button.new()
	next.text = "下一页"
	next.add_theme_font_size_override("font_size", 28)
	next.pressed.connect(_turn_page.bind(1))
	navigation.add_child(next)
	_render_page()
	if animate_progress_two:
		_close_button.hide()
		_navigation.hide()
		_notice.hide()
		var note := load("res://screens/story/art/diary_note.png") as Texture2D
		_page_image.texture = note
		_page_image.custom_minimum_size.y = 300
		_page_image.show()
		_body.hide()
		_title.hide()
		_note_waiting = true
		await get_tree().create_timer(3.0).timeout
		if not is_inside_tree():
			return
		_note_waiting = false
		_page_image.hide()
		_body.show()
		_title.show()
		var body: String = pages[page_index].body
		var split := body.find("不管了，再怎么样")
		_first_part = body.substr(0, split)
		_second_part = body
		_body.text = _first_part
		_body.visible_characters = 0
		_reveal_stage = 1

func _layout_window() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var height := maxf(120, viewport_size.y - bottom_margin - 40)
	var width := minf(minf(1200.0, viewport_size.x - 80.0), height * background_texture.get_width() / background_texture.get_height())
	_paper.position = Vector2((viewport_size.x - width) * 0.5, 24)
	_paper.size = Vector2(width, width * background_texture.get_height() / background_texture.get_width())
	_paper.position.y = viewport_size.y - bottom_margin - 16 - _paper.size.y

func _process(delta: float) -> void:
	if _reveal_stage not in [1, 3]:
		return
	_reveal_elapsed += delta * text_speed
	var count := int(_reveal_elapsed / 0.04)
	if count == 0:
		return
	_reveal_elapsed -= count * 0.04
	_body.visible_characters = mini(_body.visible_characters + count, _body.get_total_character_count())
	if _body.visible_characters == _body.get_total_character_count():
		if _reveal_stage == 1:
			_reveal_stage = 2
			interruption_requested.emit()
		else:
			_reveal_stage = 4
			_close()

func _surface_input(event: InputEvent) -> void:
	if _note_waiting:
		return
	if _reveal_stage == 2 and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if event.position.y >= get_viewport().get_visible_rect().size.y - bottom_margin:
			interruption_advanced.emit()
			_body.text = _second_part
			_body.visible_characters = _first_part.length()
			_reveal_elapsed = 0.0
			_reveal_stage = 3
			get_viewport().set_input_as_handled()

func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("393026"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _turn_page(direction: int) -> void:
	var target := page_index + direction
	if target < 0 or target >= pages.size():
		_notice.text = "已经是第一页了" if target < 0 else "已经是最后一页了"
		if _notice_tween != null:
			_notice_tween.kill()
		_notice.modulate.a = 1.0
		_notice_tween = create_tween()
		_notice_tween.tween_interval(2.0)
		_notice_tween.tween_property(_notice, "modulate:a", 0.0, 0.2)
		return
	page_index = target
	_render_page()

func _render_page() -> void:
	_title.text = pages[page_index].title
	_body.text = pages[page_index].body
	var image_path: String = pages[page_index].get("image", "")
	_page_image.texture = load(image_path) if not image_path.is_empty() else null
	_page_image.visible = _page_image.texture != null
	_page_image.custom_minimum_size.y = 330.0 if _page_image.visible else 220.0
	if page_index == 5 and _page_image.visible:
		_page_image.custom_minimum_size.y *= 1.4
	_body.visible = true
	_title.visible = true
	_counter.text = "%d / %d" % [page_index + 1, pages.size()]
	_notice.text = ""
	_scroll.scroll_vertical = 0

func _close() -> void:
	closed.emit()
	queue_free()
