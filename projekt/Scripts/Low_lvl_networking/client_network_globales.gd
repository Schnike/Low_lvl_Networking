extends Node
 
signal handle_local_id_assignment(local_id: int)
signal handle_remote_id_assignment(remote_id: int)
signal handle_player_position(player_position: PlayerPosition)
signal handle_laser_position(laser_position: LaserPosition)
signal laser_spawn_received(spawn: LaserSpawn)
signal laser_destroy_received(laser_id: int)
signal player_died(peer_id: int)
signal game_over(winner_name: String) 
# Lobby-Signale
signal player_joined_lobby(peer_id: int, player_name: String)
signal player_left_lobby(peer_id: int)
signal lobby_state_received(players: Dictionary)
signal game_start_received()


var id: int = -1
var remote_ids: Array[int]
var lobby_players: Dictionary = {}
var local_player_name: String = "Spieler"
var map_seed: int = 0
 
func _ready() -> void:
	LowLvlNetworkHandler.on_client_packet.connect(on_client_packet)
	LowLvlNetworkHandler.one_connected_to_server.connect(_on_connected_to_server)
 
func _on_connected_to_server() -> void:
	LobbyInfo.create(id, local_player_name).send(LowLvlNetworkHandler.server_peer)

 
func on_client_packet(data: PackedByteArray) -> void:
	var packet_type: int = data.decode_u8(0)
	
	match packet_type:
		PacketInfo.PACKET_TYPE.ID_ASSIGNMENT:
			manage_ids(IDAssignement.create_from_data(data))
		PacketInfo.PACKET_TYPE.PLAYER_POSITION:
			handle_player_position.emit(PlayerPosition.create_from_data(data))
		PacketInfo.PACKET_TYPE.LASER_POSITION:
			handle_laser_position.emit(LaserPosition.create_from_data(data))
		PacketInfo.PACKET_TYPE.LASER_SPAWN:
			laser_spawn_received.emit(LaserSpawn.create_from_data(data))
		PacketInfo.PACKET_TYPE.LASER_DESTROY:
			var ld := LaserDestroy.create_from_data(data)
			laser_destroy_received.emit(ld.laser_id)
		PacketInfo.PACKET_TYPE.GAME_START:
			var gs := GameStart.create_from_data(data)
			game_start_received.emit(gs.map_seed)
		PacketInfo.PACKET_TYPE.LOBBY_INFO:
			_handle_lobby_info(data)
		PacketInfo.PACKET_TYPE.LOBBY_STATE:
			_handle_lobby_state(data)
		PacketInfo.PACKET_TYPE.PLAYER_LEFT:
			_handle_player_left(data)
		PacketInfo.PACKET_TYPE.GAME_START:
			game_start_received.emit()
		PacketInfo.PACKET_TYPE.PLAYER_DEATH:
			var death := PlayerDeath.create_from_data(data)
			player_died.emit(death.id)
		PacketInfo.PACKET_TYPE.GAME_OVER:
			var go := GameOver.create_from_data(data)
			var winner_name: String = lobby_players.get(go.winner_id, "Unbekannt")
			game_over.emit(winner_name)
		_:
			push_error("Packet type with index ", data[0], " unhandled!")
			
func manage_ids(id_assignment: IDAssignement) -> void:
	if id == -1:
		id = id_assignment.id
		handle_local_id_assignment.emit(id_assignment.id)
		remote_ids = id_assignment.remote_ids
		for remote_id in remote_ids:
			if remote_id == id: continue
			handle_remote_id_assignment.emit(remote_id)
		
		_on_connected_to_server()
	else:
		remote_ids.append(id_assignment.id)
		handle_remote_id_assignment.emit(id_assignment.id)
 
# ── Lobby ──────────────────────────────────────────────────────────────────
 
func _handle_lobby_info(data: PackedByteArray) -> void:
	var info := LobbyInfo.create_from_data(data)
	lobby_players[info.peer_id] = info.player_name
	player_joined_lobby.emit(info.peer_id, info.player_name)
 
func _handle_lobby_state(data: PackedByteArray) -> void:
	var state := LobbyState.create_from_data(data)
	lobby_players = state.players
	lobby_state_received.emit(lobby_players)
 
func _handle_player_left(data: PackedByteArray) -> void:
	var info := PlayerLeft.create_from_data(data)
	lobby_players.erase(info.peer_id)
	player_left_lobby.emit(info.peer_id)
