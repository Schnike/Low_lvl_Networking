extends Node
 
signal handle_local_id_assignment(local_id: int)
signal handle_remote_id_assignment(remote_id: int)
signal handle_player_position(player_position: PlayerPosition)
 
# Lobby-Signale
signal player_joined_lobby(peer_id: int, player_name: String)
signal player_left_lobby(peer_id: int)
signal lobby_state_received(players: Dictionary)
signal game_start_received()
 
var id: int = -1
var remote_ids: Array[int]
 
## peer_id → player_name (lokale Kopie der Lobby)
var lobby_players: Dictionary = {}
 
## Wird gesetzt bevor start_client() aufgerufen wird
var local_player_name: String = "Spieler"
 
func _ready() -> void:
	LowLvlNetworkHandler.on_client_packet.connect(on_client_packet)
	LowLvlNetworkHandler.one_connected_to_server.connect(_on_connected_to_server)
 
func _on_connected_to_server() -> void:
	# Direkt nach Verbindung den eigenen Namen senden
	LobbyInfo.create(local_player_name).send(LowLvlNetworkHandler.server_peer)
 
func on_client_packet(data: PackedByteArray) -> void:
	var packet_type: int = data.decode_u8(0)
	
	match packet_type:
		PacketInfo.PACKET_TYPE.ID_ASSIGNMENT:
			manage_ids(IDAssignement.create_from_data(data))
		PacketInfo.PACKET_TYPE.PLAYER_POSITION:
			handle_player_position.emit(PlayerPosition.create_from_data(data))
		PacketInfo.PACKET_TYPE.LOBBY_INFO:
			_handle_lobby_info(data)
		PacketInfo.PACKET_TYPE.LOBBY_STATE:
			_handle_lobby_state(data)
		PacketInfo.PACKET_TYPE.PLAYER_LEFT:
			_handle_player_left(data)
		PacketInfo.PACKET_TYPE.GAME_START:
			game_start_received.emit()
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
	else:
		remote_ids.append(id_assignment.id)
		handle_remote_id_assignment.emit(id_assignment.id)
 
# ── Lobby ──────────────────────────────────────────────────────────────────
 
func _handle_lobby_info(data: PackedByteArray) -> void:
	# Der Server schickt uns LOBBY_INFO wenn ein anderer Spieler beitritt
	# peer_id kommt hier NICHT mit – wir nutzen den noch unbekannten remote_id
	# Stattdessen: Server schickt LobbyState → daher ignorieren wir reine LOBBY_INFO
	# vom Server und warten auf LOBBY_STATE für den Erstzustand.
	# Für *neue* Spieler nach uns schickt der Server LOBBY_INFO mit einem Workaround:
	# Wir lesen id aus Byte[1] wenn vorhanden.
	if data.size() < 3:
		return
	var peer_id: int    = data.decode_u8(1)
	var name: String    = data.slice(2).get_string_from_utf8()
	lobby_players[peer_id] = name
	player_joined_lobby.emit(peer_id, name)
 
func _handle_lobby_state(data: PackedByteArray) -> void:
	var state := LobbyState.create_from_data(data)
	lobby_players = state.players
	lobby_state_received.emit(lobby_players)
 
func _handle_player_left(data: PackedByteArray) -> void:
	var info := PlayerLeft.create_from_data(data)
	lobby_players.erase(info.peer_id)
	player_left_lobby.emit(info.peer_id)
