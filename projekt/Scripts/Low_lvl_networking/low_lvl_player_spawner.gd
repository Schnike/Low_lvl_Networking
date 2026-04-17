extends Node

const LOW_LEVEL_NETWORK_PLAYER = preload("res://Objects/Player/player.tscn")

func _ready() -> void:
	if LowLvlNetworkHandler.is_server:
		for peer_id in ServerNetworkGlobals.peer_ids:
			spawn_player(peer_id)
		LowLvlNetworkHandler.on_peer_connected.connect(spawn_player)
	else:
		if ClientNetworkGlobales.id != -1:
			spawn_player(ClientNetworkGlobales.id)
		for remote_id in ClientNetworkGlobales.remote_ids:
			if remote_id != ClientNetworkGlobales.id:
				spawn_player(remote_id)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func spawn_player(id: int) -> void:
	var player = LOW_LEVEL_NETWORK_PLAYER.instantiate()
	player.owner_id = id
	player.name = str(id) # optional
	call_deferred("add_child", player)
