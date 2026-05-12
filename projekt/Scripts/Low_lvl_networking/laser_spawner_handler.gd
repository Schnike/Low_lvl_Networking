extends Node

@export var laser_scene: PackedScene
@onready var laser_handler = self
var _remote_lasers: Dictionary = {}
func _ready():
	ClientNetworkGlobales.laser_spawn_received.connect(_on_laser_spawn)
	ServerNetworkGlobals.laser_spawn_received.connect(_on_laser_spawn_server)
	ClientNetworkGlobales.laser_destroy_received.connect(_destroy_remote_laser)
	ServerNetworkGlobals.laser_destroy_received.connect(_destroy_remote_laser)

func _on_laser_spawn(spawn: LaserSpawn) -> void:
	# Nur spawnen wenn NICHT der Authority-Spieler (der hat ihn schon lokal gespawnt)
	var is_mine: bool
	if LowLvlNetworkHandler.is_server:
		is_mine = spawn.owner_id == 0
	else:
		is_mine = spawn.owner_id == ClientNetworkGlobales.id
	if is_mine: return

	_spawn_laser(spawn)

func _on_laser_spawn_server(spawn: LaserSpawn) -> void:
	# Server spawnt den Laser des Clients lokal
	if spawn.owner_id == 0: return  # Host hat schon lokal gespawnt
	_spawn_laser(spawn)

func _spawn_laser(spawn: LaserSpawn) -> void:
	_destroy_remote_laser(spawn.owner_id)
	var l = laser_scene.instantiate()
	l.owner_id = spawn.owner_id
	l.global_position = spawn.position
	l.rotation = spawn.rotation
	laser_handler.add_child(l)
	_remote_lasers[spawn.owner_id] = l

func _destroy_remote_laser(owner_id: int) -> void:
	if not _remote_lasers.has(owner_id):
		return
	var laser = _remote_lasers[owner_id]
	_remote_lasers.erase(owner_id)
	if is_instance_valid(laser):
		laser.queue_free()
