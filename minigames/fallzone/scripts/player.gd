extends CharacterBody2D

const Config = preload("res://minigames/fallzone/scripts/game_config.gd")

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

@onready var animation: AnimationPlayer = $Visual/AnimationPlayer


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = config.player_size
	$CollisionShape2D.shape = shape
	var sprite: Sprite2D = $Visual/Sprite2D
	sprite.scale = config.player_size / sprite.texture.get_size()
	health = max_health
	set_active(false)


func reset(spawn_position: Vector2) -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	facing = Vector2.DOWN
	health = max_health
	animation.play(&"RESET")
	animation.advance(0.0)
	health_changed.emit(health)


func set_active(active: bool) -> void:
	set_physics_process(active)
	if not active:
		velocity = Vector2.ZERO


func take_damage() -> void:
	if health == 0:
		return
	health -= 1
	animation.stop()
	animation.play(&"hit")
	health_changed.emit(health)


func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if direction != Vector2.ZERO:
		facing = direction
	velocity = direction * speed
	move_and_slide()
