extends Node2D

# Local dimensions of the playable area between the inner wall faces.
@export var field_size := Vector2(1760, 920)

@onready var player_spawn: Marker2D = $PlayerSpawn
@onready var fragment_spawner = $FragmentSpawner


func play_bounds() -> Rect2:
	return Rect2(to_global(Vector2.ZERO), field_size)
