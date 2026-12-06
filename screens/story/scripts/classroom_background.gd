extends Control
## 教室背景；在 Inspector 设置 classroom_texture 可替换为正式素材。

@export var classroom_texture: Texture2D = preload("res://screens/story/art/classroom.png")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	if classroom_texture:
		draw_texture_rect(classroom_texture, Rect2(Vector2.ZERO, size), false)
		return
	draw_set_transform(Vector2.ZERO, 0.0, size / Vector2(1840, 1080))
	draw_rect(Rect2(0, 0, 1840, 1080), Color("d7d4c4"))
	draw_rect(Rect2(0, 610, 1840, 470), Color("9b8872"))
	draw_rect(Rect2(530, 135, 1000, 350), Color("73644e"))
	draw_rect(Rect2(545, 150, 970, 320), Color("355a50"))
	for index in range(3):
		draw_rect(Rect2(35 + index * 150, 150, 125, 350), Color("b6d4d9"))
		draw_line(Vector2(35 + index * 150, 325), Vector2(160 + index * 150, 325), Color("f0eadb"), 7)
	for row in range(3):
		for column in range(4):
			var desk := Rect2(240 + column * 390 - row * 40, 570 + row * 155, 270 + row * 25, 80)
			draw_rect(desk, Color("ad784d"))
			draw_line(desk.position + Vector2(20, 80), desk.position + Vector2(20, 135), Color("4d4d48"), 10)
			draw_line(desk.end - Vector2(20, 0), desk.end + Vector2(-20, 55), Color("4d4d48"), 10)
	draw_set_transform(Vector2.ZERO)
