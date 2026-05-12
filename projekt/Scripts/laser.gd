extends Area2D

@export var speed := 500.0
var movment_vector := Vector2(0, -1)
var is_authority: bool:
	get: 
		if LowLvlNetworkHandler.is_server:
			return owner_id == 0
		return owner_id == ClientNetworkGlobales.id
var owner_id: int
func _enter_tree() -> void:
	ServerNetworkGlobals.handle_laser_position.connect(server_handle_laser_position)
	ClientNetworkGlobales.handle_laser_position.connect(client_handle_laser_position)

func _exit_tree() -> void:
	ServerNetworkGlobals.handle_laser_position.disconnect(server_handle_laser_position)
	ClientNetworkGlobales.handle_laser_position.disconnect(client_handle_laser_position)

func _physics_process(delta: float) -> void:
	
	if !is_authority: return
	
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
	
	if LowLvlNetworkHandler.is_server:
		LaserPosition.create(owner_id, global_position, global_rotation).broadcast(LowLvlNetworkHandler.connection)	
	else:
		LaserPosition.create(owner_id, global_position, global_rotation).send(LowLvlNetworkHandler.server_peer)

func _broadcast_destroy() -> void:
	if LowLvlNetworkHandler.is_server:
		LaserDestroy.create(owner_id).broadcast(LowLvlNetworkHandler.connection)
	else:
		LaserDestroy.create(owner_id).send(LowLvlNetworkHandler.server_peer)

func _on_timer_timeout() -> void:
	if is_authority:
		_broadcast_destroy()
	queue_free()

func server_handle_laser_position(peer_id: int, laser_position: LaserPosition) -> void:
	if owner_id != peer_id: return
	global_position = laser_position.position
	global_rotation = laser_position.rotation
	LaserPosition.create(owner_id, global_position, global_rotation).broadcast(LowLvlNetworkHandler.connection)
	
func client_handle_laser_position(laser_position: LaserPosition) -> void:
	if is_authority || owner_id != laser_position.id: return
	global_rotation = laser_position.rotation
	global_position = laser_position.position
