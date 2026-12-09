extends CanvasLayer
## 独立顶层文字演出，期间消费全部输入，结束后释放。

signal finished


const PHRASE_FONT_SIZE := 96
const PHRASE_INTERVAL := 0.8
var active := false


func _input(_event: InputEvent) -> void:
	if active:
		get_viewport().set_input_as_handled()


func play() -> void:
	layer = 1024
	active = true
	var shield := Control.new()
	add_child(shield)
	shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shield.mouse_filter = Control.MOUSE_FILTER_STOP
	var phrases := ["神经病吧", "又开始了", "谁知道她哪来那么多戏"]
	phrases.shuffle()
	var positions := [Vector2(0.15, 0.24), Vector2(0.57, 0.38), Vector2(0.23, 0.58)]
	var angles := [-12.0, 9.0, -7.0]
	for index in range(phrases.size()):
		var label := Label.new()
		label.text = phrases[index]
		label.add_theme_font_size_override("font_size", PHRASE_FONT_SIZE)
		label.add_theme_color_override("font_color", Color("ff0000"))
		label.add_theme_color_override("font_shadow_color", Color("29202c"))
		label.add_theme_constant_override("shadow_offset_x", 2)
		label.add_theme_constant_override("shadow_offset_y", 2)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shield.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		label.anchor_left = positions[index].x
		label.anchor_top = positions[index].y
		label.rotation_degrees = angles[index]
		if index < phrases.size() - 1:
			await get_tree().create_timer(PHRASE_INTERVAL).timeout
	await get_tree().create_timer(2.0).timeout
	shield.hide()
	active = false
	finished.emit()
	# 不要在这里 queue_free()：调用方 await play() 的续体要等本协程返回，
	# 自己释放自己会让续体跑在已释放的节点上，_effect_playing 永远不清零。
