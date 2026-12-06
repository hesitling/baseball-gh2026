extends Control
## 开始界面流程编排：节点样式和具体表现由子节点脚本负责。

const FALL_ZONE := "res://screens/story/scenes/story_screen.tscn"
@onready var exit_dialog: ConfirmationDialog = %ExitDialog
@onready var dialogue_cycle: Control = %DialogueCycle
@onready var fade_layer: ColorRect = %FadeLayer
var _starting := false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	exit_dialog.min_size = Vector2i(598, 260)
	exit_dialog.get_label().add_theme_font_size_override("font_size", 24)
	exit_dialog.get_ok_button().add_theme_font_size_override("font_size", 24)
	exit_dialog.get_cancel_button().add_theme_font_size_override("font_size", 24)
	exit_dialog.add_theme_font_size_override("title_font_size", 24)
	exit_dialog.confirmed.connect(_quit_game)
	exit_dialog.visibility_changed.connect(_pause_dialogue)

func _exit_tree() -> void:
	get_tree().auto_accept_quit = true

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_request_exit()

func _unhandled_input(event: InputEvent) -> void:
	if _starting or exit_dialog.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_request_exit()
		get_viewport().set_input_as_handled()
	elif (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		_start_game()
		get_viewport().set_input_as_handled()

func _request_exit() -> void:
	if not _starting:
		exit_dialog.popup_centered(Vector2i(598, 260))

func _pause_dialogue() -> void:
	dialogue_cycle.set_process(not exit_dialog.visible)

func _quit_game() -> void:
	get_tree().quit()

func _start_game() -> void:
	_starting = true
	dialogue_cycle.stop_cycle()
	var transition := create_tween()
	transition.tween_property(fade_layer, "color:a", 1.0, 0.45)
	transition.tween_callback(func():
		var error := get_tree().change_scene_to_file(FALL_ZONE)
		if error != OK:
			_starting = false
			fade_layer.color.a = 0.0
			dialogue_cycle.start_cycle()
			push_error("无法进入坠落区：%s" % error_string(error))
	)
