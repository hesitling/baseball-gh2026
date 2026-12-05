extends Control
## 副驾驶视角背景；设置 car_texture 后直接使用正式美术。

@export var car_texture: Texture2D = preload("res://screens/story/art/car.png")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	if car_texture:
		# 等比例铺满，居中裁切，保持车内透视比例。
		var texture_size := car_texture.get_size()
		var scale_factor := maxf(size.x / texture_size.x, size.y / texture_size.y)
		var drawn_size := texture_size * scale_factor
		draw_texture_rect(car_texture, Rect2((size - drawn_size) * 0.5, drawn_size), false)
		return
	draw_set_transform(Vector2.ZERO, 0.0, size / Vector2(1840, 1080))
	draw_rect(Rect2(0, 0, 1840, 1080), Color("30353b"))
	# 前挡风玻璃、远处街景和副驾驶前方仪表台。
	draw_colored_polygon(PackedVector2Array([Vector2(230, 120), Vector2(1530, 120), Vector2(1780, 650), Vector2(80, 650)]), Color("bbcdd0"))
	draw_rect(Rect2(300, 270, 190, 310), Color("899ba2"))
	draw_rect(Rect2(1300, 210, 170, 370), Color("94a7ac"))
	draw_colored_polygon(PackedVector2Array([Vector2(800, 450), Vector2(1040, 450), Vector2(1400, 650), Vector2(490, 650)]), Color("737b80"))
	draw_line(Vector2(920, 500), Vector2(920, 640), Color("e5dfbd"), 8)
	draw_rect(Rect2(0, 630, 1840, 450), Color("474c53"))
	draw_rect(Rect2(950, 710, 720, 180), Color("33383f"))
	draw_line(Vector2(990, 820), Vector2(1620, 820), Color("747a80"), 5)
	draw_circle(Vector2(390, 710), 170, Color("20252b"))
	draw_circle(Vector2(390, 710), 125, Color("656c72"))
	draw_circle(Vector2(390, 710), 60, Color("292e34"))
	draw_rect(Rect2(810, 150, 240, 80), Color("252b32"))
	draw_rect(Rect2(830, 163, 200, 48), Color("80949b"))
	draw_set_transform(Vector2.ZERO)
