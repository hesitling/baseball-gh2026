extends Node2D

# Local dimensions of the playable area between the inner wall faces.
@export var field_size := Vector2(1760, 920)

@onready var player_spawn: Marker2D = $PlayerSpawn
@onready var fragment_spawner = $FragmentSpawner
@onready var safe_zone: Control = $SafeZone


func _ready() -> void:
	safe_zone.size = field_size * 0.15
	safe_zone.position = Vector2((field_size.x - safe_zone.size.x) * 0.5, 0.0)


func safe_zone_bounds() -> Rect2:
	return safe_zone.get_global_rect()


func play_bounds() -> Rect2:
	return Rect2(to_global(Vector2.ZERO), field_size)
