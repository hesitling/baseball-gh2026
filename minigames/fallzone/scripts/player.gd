extends CharacterBody2D

const Config = preload("res://minigames/fallzone/scripts/game_config.gd")

enum AnimationState { IDLE, WALKING, HIT }

signal health_changed(health: int)

@export var config: Config = preload("res://minigames/fallzone/resources/game_config.tres")

var speed: float:
	get:
		return config.player_speed
var max_health: int:
	get:
		return config.player_max_health

var health := 0
var facing := Vector2.DOWN
var animation_state := AnimationState.IDLE
var _hit_tween: Tween

@onready var visual: AnimatedSprite2D = $Visual


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = config.player_size
	$CollisionShape2D.shape = shape
	_resize_visual()
	health = max_health
	set_active(false)


func _resize_visual() -> void:
	var frame_texture := visual.sprite_frames.get_frame_texture(visual.animation, 0)
	if frame_texture:
		visual.scale = config.player_size / frame_texture.get_size()


func reset(spawn_position: Vector2) -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	facing = Vector2.DOWN
	health = max_health
	_set_animation_state(AnimationState.IDLE)
	visual.animation = &"walk_down"
	visual.frame = 0
	visual.modulate = Color.WHITE
	if _hit_tween:
		_hit_tween.kill()
		_hit_tween = null
	health_changed.emit(health)


func set_active(active: bool) -> void:
	set_physics_process(active)
	if not active:
		velocity = Vector2.ZERO
		_set_animation_state(AnimationState.IDLE)


func take_damage() -> void:
	if health == 0:
		return
	health -= 1
	_set_animation_state(AnimationState.HIT)
	if _hit_tween:
		_hit_tween.kill()
	visual.modulate = Color(1.0, 0.45, 0.39, 1.0)
	_hit_tween = create_tween()
	_hit_tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_hit_tween.tween_property(visual, "modulate", Color.WHITE, 0.28)
	health_changed.emit(health)


func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if direction != Vector2.ZERO:
		facing = direction
		_set_animation_state(AnimationState.WALKING)
		_play_direction_animation(direction)
	else:
		_set_animation_state(AnimationState.IDLE)
	velocity = direction * speed
	move_and_slide()


func _set_animation_state(next_state: AnimationState) -> void:
	if animation_state == next_state and next_state != AnimationState.HIT:
		return
	animation_state = next_state
	match animation_state:
		AnimationState.IDLE:
			visual.pause()
		AnimationState.HIT:
			visual.pause()
		AnimationState.WALKING:
			visual.play()


func _play_direction_animation(direction: Vector2) -> void:
	var next_animation: StringName
	if absf(direction.x) > absf(direction.y):
		next_animation = &"walk_right" if direction.x > 0.0 else &"walk_left"
	else:
		next_animation = &"walk_down" if direction.y > 0.0 else &"walk_up"
	if visual.animation != next_animation:
		visual.play(next_animation)
	elif visual.is_playing() == false:
		visual.play()
