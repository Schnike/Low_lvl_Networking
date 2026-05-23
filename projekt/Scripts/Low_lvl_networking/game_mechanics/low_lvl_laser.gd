extends Area2D

@export var speed := 500.0
var movment_vector := Vector2(0, -1)
var is_authority: bool:
	get: 
		if LowLvlNetworkHandler.is_server:
			return owner_id == 0
		return owner_id == ClientNetworkGlobales.id
var owner_id: int
var laser_id: int = 0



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
	
	if self.has_overlapping_bodies():
		_broadcast_destroy()
		queue_free()
		return
	

func _broadcast_destroy() -> void:
	if LowLvlNetworkHandler.is_server:
		HostStatisticHandler.track_sent(LaserDestroy.create(owner_id, laser_id).encode())
		LaserDestroy.create(owner_id, laser_id).broadcast(LowLvlNetworkHandler.connection)
	else:
		PeerStatisticHandler.track_sent(LaserDestroy.create(owner_id, laser_id).encode())
		LaserDestroy.create(owner_id, laser_id).send(LowLvlNetworkHandler.server_peer)

func _on_timer_timeout() -> void:
	if is_authority:
		_broadcast_destroy()
	queue_free()
