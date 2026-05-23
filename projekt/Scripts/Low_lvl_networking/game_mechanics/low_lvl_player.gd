extends CharacterBody2D


@export var acceleration := 10.0
@export var max_speed := 350.0
@export var rotation_speed := 250.0
@export var firerate := 0.2
@onready var muzzle = $Muzzle
@onready var collider = $Area2D
@export var laser_scene: PackedScene
var is_authority: bool:
	get: 
		if LowLvlNetworkHandler.is_server:
			return owner_id == 0
		return owner_id == ClientNetworkGlobales.id

var owner_id: int
var shoot_cd = false
var _is_dead  := false
var _laser_counter: int = 0

func _enter_tree() -> void:
	ServerNetworkGlobals.handle_player_position.connect(server_handle_player_position)
	ClientNetworkGlobales.handle_player_position.connect(client_handle_player_position)

func _exit_tree() -> void:
	ServerNetworkGlobals.handle_player_position.disconnect(server_handle_player_position)
	ClientNetworkGlobales.handle_player_position.disconnect(client_handle_player_position)

func _physics_process(delta: float) -> void:
	
	if !is_authority: return
	
	var input_vector := Vector2(0, Input.get_axis("move_foward", "move_backward"))
	velocity += input_vector.rotated(rotation) * acceleration
	velocity = velocity.limit_length(max_speed)
	
	if Input.is_action_pressed("turn_right"):
		rotate(deg_to_rad(rotation_speed*delta))
	if Input.is_action_pressed("turn_left"):
		rotate(deg_to_rad(-rotation_speed*delta))

	if input_vector.y == 0:
		velocity = velocity.move_toward(Vector2.ZERO, 3)
	
	if Input.is_action_pressed("shoot"):
		if !shoot_cd:
			shoot_cd = true
			shoot_laser()
			await get_tree().create_timer(firerate).timeout
			shoot_cd = false

	move_and_slide()
	
	if !_is_dead:
		_check_death()
		
	var screen_size = get_viewport_rect().size
	if global_position.y < 0:
		global_position.y = screen_size.y
	elif global_position.y > screen_size.y:
		global_position.y = 0
	if global_position.x < 0:
		global_position.x = screen_size.x
	elif global_position.x > screen_size.x:
		global_position.x = 0
	
	if LowLvlNetworkHandler.is_server:
		HostStatisticHandler.track_sent(PlayerPosition.create(owner_id, global_position, global_rotation).encode())
		PlayerPosition.create(owner_id, global_position, global_rotation).broadcast(LowLvlNetworkHandler.connection)	
	else:
		PeerStatisticHandler.track_sent(PlayerPosition.create(owner_id, global_position, global_rotation).encode())
		PlayerPosition.create(owner_id, global_position, global_rotation).send(LowLvlNetworkHandler.server_peer)
		
func shoot_laser():
	_laser_counter = (_laser_counter + 1) % 256
	var l = laser_scene.instantiate()
	l.owner_id = owner_id
	l.laser_id = _laser_counter
	l.global_position = muzzle.global_position
	l.rotation = rotation
	get_tree().current_scene.get_node("LaserHandler").add_child(l)
	# Spawn-Paket senden damit Remote-Spieler den Laser auch sehen
	var spawn := LaserSpawn.create(owner_id, _laser_counter, l.global_position, l.rotation)
	if LowLvlNetworkHandler.is_server:
		HostStatisticHandler.track_sent(spawn.encode())
		spawn.broadcast(LowLvlNetworkHandler.connection)
	else:
		PeerStatisticHandler.track_sent(spawn.encode())
		spawn.send(LowLvlNetworkHandler.server_peer)
	

func server_handle_player_position(peer_id: int, player_position: PlayerPosition) -> void:
	if owner_id != peer_id: return
	global_position = player_position.position
	global_rotation = player_position.rotation
	HostStatisticHandler.track_sent(PlayerPosition.create(owner_id, global_position, global_rotation).encode())
	PlayerPosition.create(owner_id, global_position, global_rotation).broadcast(LowLvlNetworkHandler.connection)
	
func client_handle_player_position(player_position: PlayerPosition) -> void:
	if is_authority || owner_id != player_position.id: return
	global_rotation = player_position.rotation
	global_position = player_position.position

func _report_death(victim_id: int) -> void:
	_is_dead = true   # kein weiterer Aufruf bis dieser Node entfernt wird
	print("Player ",victim_id," died")
	if LowLvlNetworkHandler.is_server:
		HostStatisticHandler.track_sent(PlayerDeath.create(victim_id).encode())
		ServerNetworkGlobals.report_player_death(victim_id)
	else:
		PeerStatisticHandler.track_sent(PlayerDeath.create(victim_id).encode())
		PlayerDeath.create(victim_id).send(LowLvlNetworkHandler.server_peer)

func _check_death() -> void:
	# Laser sind Area2D → has_overlapping_areas()
	for area in collider.get_overlapping_areas():
		if "owner_id" in area and area.owner_id != owner_id:
			# Fremder Laser trifft uns
			_report_death(owner_id)
			return
