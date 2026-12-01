extends CharacterBody2D

signal health_changed(health: int)

@export var speed: float = 475.0
@export_range(1, 10, 1) var max_health := 3

var health := 0
var facing := Vector2.DOWN

@onready var animation: AnimationPlayer = $Visual/AnimationPlayer


func _ready() -> void:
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
