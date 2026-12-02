extends Node2D

const Config = preload("res://minigames/fallzone/scripts/game_config.gd")

signal hit(body: Node2D)

@export var config: Config = preload("res://minigames/fallzone/resources/game_config.tres")

@onready var warning_timer: Timer = $WarningTimer
@onready var warning_visual: Node2D = $WarningVisual
@onready var progress_circle: Sprite2D = $WarningVisual/ProgressCircle
@onready var impact_visual: Node2D = $ImpactVisual
@onready var impact_animation: AnimationPlayer = $AnimationPlayer
@onready var impact_area: Area2D = $ImpactArea
@onready var impact_shape: CollisionShape2D = $ImpactArea/CollisionShape2D


func warning_duration() -> float:
	return config.warning_duration


func impact_radius() -> float:
	return config.impact_radius


func _ready() -> void:
	warning_timer.wait_time = config.warning_duration
	var shape := CircleShape2D.new()
	shape.radius = config.impact_radius
	impact_shape.shape = shape
	var diameter := Vector2.ONE * impact_radius() * 2.0
	warning_visual.scale = diameter / $WarningVisual/Limit.get_rect().size
	$ImpactVisual/Flash.scale = diameter / $ImpactVisual/Flash.get_rect().size
	progress_circle.scale = Vector2.ZERO
	warning_timer.start()


func _process(_delta: float) -> void:
	var progress := 1.0 - warning_timer.time_left / warning_timer.wait_time
	progress_circle.scale = Vector2.ONE * clampf(progress, 0.0, 1.0)


func cancel_if_pending() -> void:
	if not warning_timer.is_stopped():
		warning_timer.stop()
		hide()
		queue_free()


func _on_warning_elapsed() -> void:
	set_process(false)
	warning_visual.hide()
	impact_visual.show()
	impact_animation.play(&"impact")

	# Query the current physics positions once, on the physics timer's timeout.
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = impact_shape.shape
	query.transform = impact_shape.global_transform
	query.collision_mask = impact_area.collision_mask
	var already_hit: Dictionary[Node2D, bool] = {}
	for result in get_world_2d().direct_space_state.intersect_shape(query):
		if already_hit.has(result.collider):
			continue
		already_hit[result.collider] = true
		hit.emit(result.collider)


func _on_animation_finished(animation_name: StringName) -> void:
	if animation_name == &"impact":
		queue_free()
