extends Control
## 开始界面流程编排：节点样式和具体表现由子节点脚本负责。

const FALL_ZONE := "res://screens/story/scenes/story_screen.tscn"
const MENU_BGM := "res://screens/story/audio/bgm_main_menu.ogg"
const DialogicPortraitsGuard = preload("res://screens/story/scripts/dialogic_portraits_guard.gd")
const DEBUG_CHEAT_CODE := "0f144a8e7852325cacd84f532d8399bbc62ae9b2"
const DEBUG_SKIP_FALLZONE_CHEAT_CODE := "dccc9f8de45b04512cfed093af857ee7f9dc29a8"
const DEBUG_SKIP_FALLZONE_META := "debug_skip_fallzone"
const DEBUG_SKIP_HOMEWORK_META := "debug_skip_homework"
@onready var exit_dialog: ConfirmationDialog = %ExitDialog
@onready var dialogue_cycle: Control = %DialogueCycle
@onready var fade_layer: ColorRect = %FadeLayer
@onready var debug_cheat_panel: PanelContainer = %DebugCheatPanel
@onready var debug_cheat_input: LineEdit = %DebugCheatInput
@onready var debug_cheat_status: Label = %DebugCheatStatus
var _starting := false

func _ready() -> void:
	# 提前初始化并隐藏剧情布局，避免进入剧情时 Dialogic.start() 清空正在播放的音乐。
	DialogicPortraitsGuard.drop_stale_entries(Dialogic)
	DialogicPortraitsGuard.sanitize_animation_meta(Dialogic)
	Dialogic.clear()
	var layout: Node = Dialogic.Styles.load_style()
	layout.hide()
	get_tree().auto_accept_quit = false
	exit_dialog.min_size = Vector2i(598, 260)
	exit_dialog.get_label().add_theme_font_size_override("font_size", 24)
	exit_dialog.get_ok_button().add_theme_font_size_override("font_size", 24)
	exit_dialog.get_cancel_button().add_theme_font_size_override("font_size", 24)
	exit_dialog.add_theme_font_size_override("title_font_size", 24)
	exit_dialog.confirmed.connect(_quit_game)
	exit_dialog.visibility_changed.connect(_pause_dialogue)

	# 作弊入口只在 Debug 导出/运行环境中显示，并在逻辑层再次校验，避免
	# Release 导出仅靠隐藏 UI 仍然可以触发调试跳转。
	debug_cheat_panel.visible = OS.is_debug_build()
	if OS.is_debug_build():
		debug_cheat_input.text_submitted.connect(_submit_debug_cheat_code)
		debug_cheat_panel.get_node("Content/Row/Submit").pressed.connect(_submit_debug_cheat_code)

	# clear() 会延迟释放旧播放器，等一帧后再启动，避免对旧节点创建渐出动画。
	await get_tree().process_frame
	Dialogic.Audio.update_audio("music", MENU_BGM, {"fade_length": 0.5})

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

func _submit_debug_cheat_code(_submitted_text: String = "") -> void:
	if not OS.is_debug_build() or _starting:
		return
	var code := debug_cheat_input.text.strip_edges()
	get_tree().remove_meta(DEBUG_SKIP_HOMEWORK_META)
	get_tree().remove_meta(DEBUG_SKIP_FALLZONE_META)
	if code == DEBUG_CHEAT_CODE:
		debug_cheat_status.text = "已启用调试跳转：跳过作业小游戏"
		get_tree().set_meta(DEBUG_SKIP_HOMEWORK_META, true)
	elif code == DEBUG_SKIP_FALLZONE_CHEAT_CODE:
		debug_cheat_status.text = "已启用调试跳转：跳过 Fallzone"
		get_tree().set_meta(DEBUG_SKIP_FALLZONE_META, true)
	else:
		debug_cheat_status.text = "作弊码无效"
		debug_cheat_input.grab_focus()
		return
	_start_game()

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
			get_tree().remove_meta(DEBUG_SKIP_HOMEWORK_META)
			get_tree().remove_meta(DEBUG_SKIP_FALLZONE_META)
			push_error("无法进入剧情：%s" % error_string(error))
	)
