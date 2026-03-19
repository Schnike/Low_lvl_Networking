extends Area2D

@export var speed := 500.0
var movment_vector := Vector2(0, -1)

func _physics_process(delta: float) -> void:
	global_position += movment_vector.rotated(rotation) * speed * delta
	
	var screen_size = get_viewport_rect().size

	if global_position.y < 0:
		global_position.y = screen_size.y
	elif global_position.y > screen_size.y:
		global_position.y = 0
	if global_position.x < 0:
		global_position.x = screen_size.x
	elif global_position.x > screen_size.x:
		global_position.x = 0

func _on_timer_timeout() -> void:
	queue_free()
