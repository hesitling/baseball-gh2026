extends Control

const Config = preload("res://minigames/fallzone/scripts/game_config.gd")

signal action_requested
signal pause_requested

@export var config: Config = preload("res://minigames/fallzone/resources/game_config.tres")

var _damage_flash_tween: Tween
var _failure_overlay_tween: Tween

@onready var damage_flash: ColorRect = $DamageFlash
@onready var time_caption: Label = %TimeCaption
@onready var objective_label: Label = %ObjectiveLabel
@onready var time_label: Label = %TimeLabel
@onready var time_bar: ProgressBar = %TimeBar
@onready var health_bar: ProgressBar = %HealthBar
@onready var overlay: Control = $RoundOverlay
@onready var overlay_title: Label = %OverlayTitle
@onready var overlay_description: Label = %OverlayDescription
@onready var action_button: Button = %ActionButton
@onready var pause_button: Button = %PauseButton
@onready var _overlay_card: Panel = $RoundOverlay/Card
@onready var _overlay_shade: ColorRect = $RoundOverlay/Shade
@onready var failure_overlay: Control = $FailureOverlay
@onready var _enter_hint: Label = $RoundOverlay/Card/EnterHint
@onready var _full_card_height := _overlay_card.size.y
@onready var _full_action_top := action_button.position.y


func _ready() -> void:
	var health_background := health_bar.get_theme_stylebox(&"background").duplicate() as StyleBoxFlat
	health_background.bg_color.a = config.spent_health_opacity
	health_bar.add_theme_stylebox_override(&"background", health_background)


func set_arena_bounds(bounds: Rect2) -> void:
	var arena_hud: Control = $ArenaHUD
	arena_hud.position = bounds.position
	arena_hud.size = bounds.size
	_overlay_shade.position = bounds.position
	_overlay_shade.size = bounds.size
	_center_overlay_card()


func _center_overlay_card() -> void:
	_overlay_card.position = _overlay_shade.get_rect().get_center() - _overlay_card.size * 0.5


func configure(duration: float, lives: int) -> void:
	_reset_damage_flash()
	time_bar.max_value = duration
	health_bar.max_value = lives
	health_bar.value = lives


func set_phase(duration: float, escaping: bool) -> void:
	time_bar.max_value = duration
	time_caption.text = "撤离倒计时" if escaping else "生存倒计时"
	objective_label.text = "前往顶部安全区 · 躲避碎片！" if escaping else "躲避碎片，等待安全区出现"


func update_time(seconds: float) -> void:
	time_label.text = "%05.2f" % seconds
	time_label.theme_type_variation = &"WarningLabel" if seconds < config.time_warning_threshold and seconds > 0.0 else &""
	time_bar.value = seconds


func update_health(lives: int) -> void:
	if lives < health_bar.value:
		_play_damage_flash()
	elif lives > health_bar.value:
		_reset_damage_flash()
	health_bar.value = lives


func _play_damage_flash() -> void:
	_reset_damage_flash()
	damage_flash.color.a = config.damage_flash_opacity
	_damage_flash_tween = create_tween()
	_damage_flash_tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_damage_flash_tween.tween_property(damage_flash, "color:a", 0.0, config.damage_flash_duration)


func _reset_damage_flash() -> void:
	if _damage_flash_tween:
		_damage_flash_tween.kill()
		_damage_flash_tween = null
	damage_flash.color.a = 0.0


func show_overlay(title: String, description: String, action: String, accent: StringName = &"primary") -> void:
	overlay_title.text = title
	overlay_description.text = description
	action_button.text = action
	var has_description := not description.is_empty()
	overlay_description.visible = has_description
	_enter_hint.visible = has_description
	if has_description:
		action_button.position.y = _full_action_top
		_overlay_card.size.y = _full_card_height
	else:
		action_button.position.y = overlay_title.get_rect().end.y + 28.0
		_overlay_card.size.y = action_button.get_rect().end.y + overlay_title.position.y
	_center_overlay_card()
	pause_button.hide()
	overlay.show()

	overlay.modulate.a = 1.0

func show_failure_effect(message: String) -> void:
	# 保留失败信息供回顾/测试使用，但用全屏黑底白字替代可点击的失败卡片。
	show_overlay("挑战失败", message, "再试一次", &"error")
	overlay.modulate.a = 0.0
	if _failure_overlay_tween:
		_failure_overlay_tween.kill()
	failure_overlay.modulate.a = 0.0
	failure_overlay.show()
	_failure_overlay_tween = create_tween()
	_failure_overlay_tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_failure_overlay_tween.tween_property(failure_overlay, "modulate:a", 1.0, 0.8)


func _hide_failure_effect() -> void:
	if _failure_overlay_tween:
		_failure_overlay_tween.kill()
		_failure_overlay_tween = null
	failure_overlay.modulate.a = 0.0
	failure_overlay.hide()


func hide_overlay() -> void:
	_hide_failure_effect()
	overlay.hide()
	pause_button.show()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_on_pause_pressed()
		get_viewport().set_input_as_handled()
	elif overlay.visible and event.is_action_pressed(&"ui_accept"):
		_on_action_pressed()
		get_viewport().set_input_as_handled()


func _on_action_pressed() -> void:
	action_requested.emit()


func _on_pause_pressed() -> void:
	pause_requested.emit()
