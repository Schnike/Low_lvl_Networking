extends Node
 
signal handle_player_position(peer_id: int, player_position: PlayerPosition)
signal player_joined_lobby(peer_id: int, player_name: String)
signal player_left_lobby(peer_id: int)
signal game_started()
 
var peer_ids: Array[int]
 
## peer_id → player_name  (nur in der Lobby befüllte)
var lobby_players: Dictionary = {}
 
func _ready() -> void:
	LowLvlNetworkHandler.on_peer_connected.connect(on_peer_connected)
	LowLvlNetworkHandler.one_peer_disconnected.connect(one_peer_disconnected)
	LowLvlNetworkHandler.one_server_packet.connect(one_server_packet)
 
func on_peer_connected(peer_id: int) -> void:
	peer_ids.append(peer_id)
	IDAssignement.create(peer_id, peer_ids).broadcast(LowLvlNetworkHandler.connection)
 
func one_peer_disconnected(peer_id: int) -> void:
	peer_ids.erase(peer_id)
	
	if lobby_players.has(peer_id):
		lobby_players.erase(peer_id)
		player_left_lobby.emit(peer_id)
		# Alle anderen über den Abgang informieren
		PlayerLeft.create(peer_id).broadcast(LowLvlNetworkHandler.connection)
 
func one_server_packet(peer_id: int, data: PackedByteArray) -> void:
	var packet_type: int = data.decode_u8(0)
	match packet_type:
		PacketInfo.PACKET_TYPE.PLAYER_POSITION:
			handle_player_position.emit(peer_id, PlayerPosition.create_from_data(data))
		
		PacketInfo.PACKET_TYPE.LOBBY_INFO:
			_handle_lobby_info(peer_id, data)
		
		_:
			push_error("Packet type with index ", data[0], " unhandled!")
 
# ── Lobby ──────────────────────────────────────────────────────────────────
 
func _handle_lobby_info(peer_id: int, data: PackedByteArray) -> void:
	var info := LobbyInfo.create_from_data(data)
	var name := info.player_name.strip_edges()
	if name.is_empty():
		name = "Spieler_%d" % peer_id
	
	lobby_players[peer_id] = name
	player_joined_lobby.emit(peer_id, name)
	
	# 1. Neuen Client über alle aktuellen Spieler informieren
	var peer : ENetPacketPeer = LowLvlNetworkHandler.client_peers.get(peer_id)
	if peer:
		LobbyState.create(lobby_players).send(peer)
	
	# 2. Alle anderen über den neuen Spieler informieren
	var join_packet := LobbyInfo.create(peer_id, name)
	join_packet.packet_type = PacketInfo.PACKET_TYPE.LOBBY_INFO
	for pid in LowLvlNetworkHandler.client_peers:
		if pid == peer_id:
			continue
		join_packet.send(LowLvlNetworkHandler.client_peers[pid])
 
func start_game() -> void:
	if not LowLvlNetworkHandler.is_server:
		push_error("Nur der Server kann das Spiel starten!")
		return
	GameStart.create().broadcast(LowLvlNetworkHandler.connection)
	game_started.emit()
