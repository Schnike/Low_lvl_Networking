class_name ObjectSpawner extends Node2D

@export var x: int = 220
@export var point_1: Vector2 = Vector2(x,x)
@export var point_2: Vector2 = Vector2(1920-x,1080-x)
@export var astroids_small: Array
@export var astroids_middle: Array
@export var astroids_big: Array
const MIN_DIST = { "s": 80.0, "m": 140.0, "b": 220.0 }


var _spawned_positions: Array[Vector2] = []

func _ready() -> void:
	randomize()

func get_random_point_inside(p1: Vector2, p2: Vector2) -> Vector2:
	var x_value: float = randf_range(p1.x, p2.x)
	var y_value: float = randf_range(p1.y, p2.y)
	var random_point_inside: Vector2 = Vector2(x_value, y_value)
	return random_point_inside
	
	
func _get_non_overlapping_position(min_dist: float, max_attempts: int = 30) -> Vector2:
	for _i in max_attempts:
		var pos := Vector2(randf_range(point_1.x, point_2.x), randf_range(point_1.y, point_2.y))
		var valid := true
		for existing in _spawned_positions:
			if pos.distance_to(existing) < min_dist:
				valid = false
				break
		if valid:
			return pos
	push_warning("ObjectSpawner: Kein freier Platz gefunden.")
	return Vector2(randf_range(point_1.x, point_2.x), randf_range(point_1.y, point_2.y))

func _spawn(pool: Array, min_dist: float) -> void:
	if pool.is_empty():
		push_error("ObjectSpawner: Pool ist leer!")
		return
	var object_instance: Node2D = pool[randi_range(0, pool.size() - 1)].instantiate()
	var spawn_location := _get_non_overlapping_position(min_dist)
	_spawned_positions.append(spawn_location)
	object_instance.position = spawn_location
	object_instance.rotation = randf_range(0.0, TAU)
	add_child(object_instance)
	
func spawn_random() -> void:
	match randi_range(0, 2):
		0: spawn_small()
		1: spawn_middle()
		2: spawn_big()

func spawn_small()  -> void: _spawn(astroids_small,  MIN_DIST["s"])
func spawn_middle() -> void: _spawn(astroids_middle, MIN_DIST["m"])
func spawn_big()    -> void: _spawn(astroids_big,    MIN_DIST["b"])
