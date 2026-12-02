extends Control

const Config = preload("res://minigames/fallzone/scripts/game_config.gd")

signal action_requested
signal pause_requested

@export var config: Config = preload("res://minigames/fallzone/resources/game_config.tres")
@export var health_pip_scene: PackedScene

var _displayed_health := 0
var _damage_flash_tween: Tween

@onready var damage_flash: ColorRect = $DamageFlash
@onready var time_caption: Label = $TimeCaption
@onready var objective_label: Label = $ObjectiveLabel
@onready var time_label: Label = %TimeLabel
@onready var time_bar: ProgressBar = %TimeBar
@onready var health_display: HBoxContainer = %HealthDisplay
@onready var overlay: Control = $RoundOverlay
@onready var overlay_title: Label = %OverlayTitle
@onready var overlay_description: Label = %OverlayDescription
@onready var overlay_accent: ColorRect = %OverlayAccent
@onready var action_button: Button = %ActionButton
@onready var pause_button: Button = %PauseButton


func _ready() -> void:
	var shade: ColorRect = $RoundOverlay/Shade
	shade.position = config.arena_position
	shade.size = config.arena_size


func configure(duration: float, lives: int) -> void:
	_displayed_health = lives
	_reset_damage_flash()
	time_bar.max_value = duration
	for pip in health_display.get_children():
		health_display.remove_child(pip)
		pip.queue_free()
	for index in range(lives):
		health_display.add_child(health_pip_scene.instantiate())


func set_phase(duration: float, escaping: bool) -> void:
	time_bar.max_value = duration
	time_caption.text = "撤离倒计时" if escaping else "生存倒计时"
	objective_label.text = "前往顶部安全区 · 躲避碎片！" if escaping else "躲避碎片，等待安全区出现"


func update_time(seconds: float) -> void:
	time_label.text = "%05.2f" % seconds
	time_label.theme_type_variation = &"WarningLabel" if seconds < config.time_warning_threshold and seconds > 0.0 else &""
	time_bar.value = seconds


func update_health(lives: int) -> void:
	if lives < _displayed_health:
		_play_damage_flash()
	elif lives > _displayed_health:
		_reset_damage_flash()
	_displayed_health = lives
	for index in range(health_display.get_child_count()):
		var pip: Control = health_display.get_child(index)
		pip.modulate.a = 1.0 if index < lives else config.spent_health_opacity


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
	overlay_accent.color = get_theme_color(accent, &"HUD")
	action_button.text = action
	pause_button.hide()
	overlay.show()


func hide_overlay() -> void:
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
