extends Node

const LOW_LEVEL_NETWORK_PLAYER = preload("res://Objects/Player/player.tscn")

func _ready() -> void:
	if LowLvlNetworkHandler.is_server:
		LowLvlNetworkHandler.on_peer_connected.connect(spawn_player)
	else:
		ClientNetworkGlobales.handle_local_id_assignment.connect(spawn_player)
		ClientNetworkGlobales.handle_remote_id_assignment.connect(spawn_player)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func spawn_player(id: int) -> void:
	var player = LOW_LEVEL_NETWORK_PLAYER.instantiate()
	player.owner_id = id
	player.name = str(id) # optional
	call_deferred("add_child", player)
