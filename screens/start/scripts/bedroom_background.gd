extends Control
## 开始界面和卧室剧情共用的背景，可在场景中替换图片。

@export var bedroom_texture: Texture2D = preload("res://screens/start/art/bedroom.jpg")

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	if bedroom_texture:
		# 按比例铺满画面，居中裁切，避免拉伸人物与家具。
		var texture_size := bedroom_texture.get_size()
		var scale_factor := maxf(size.x / texture_size.x, size.y / texture_size.y)
		var drawn_size := texture_size * scale_factor
		draw_texture_rect(bedroom_texture, Rect2((size - drawn_size) * 0.5, drawn_size), false)
		return
	draw_set_transform(Vector2.ZERO, 0.0, size / Vector2(1840, 1080))
	draw_rect(Rect2(0, 0, 1840, 750), Color("b7a59b"))
	draw_rect(Rect2(0, 750, 1840, 330), Color("79665a"))
	draw_rect(Rect2(190, 120, 470, 470), Color("ede0c7"))
	draw_rect(Rect2(215, 145, 420, 420), Color("bac9cb"))
	draw_circle(Vector2(530, 240), 65, Color("f8e7b9"))
	draw_rect(Rect2(150, 100, 100, 540), Color("897b83"))
	draw_rect(Rect2(605, 100, 100, 540), Color("897b83"))
	draw_style_box(_panel(Color("67544f"), 28), Rect2(1010, 350, 650, 450))
	draw_style_box(_panel(Color("ded0ba"), 32), Rect2(940, 540, 810, 420))
	draw_style_box(_panel(Color("8b9a92"), 28), Rect2(940, 660, 810, 300))
	draw_rect(Rect2(730, 650, 160, 200), Color("756055"))
	draw_rect(Rect2(710, 630, 200, 30), Color("4e4541"))
	draw_set_transform(Vector2.ZERO)

func _panel(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style
