extends Node

signal laser_spawn_received(spawn: LaserSpawn)
signal laser_destroy_received(laser_id: int)
signal handle_player_position(peer_id: int, player_position: PlayerPosition)
signal player_joined_lobby(peer_id: int, player_name: String)
signal player_left_lobby(peer_id: int)
signal game_started(map_seed: int)
signal player_died(peer_id: int)         
signal game_over(winner_name: String)

var peer_ids: Array[int]
var lobby_players: Dictionary = {}
var map_seed: int = 0
var _alive_players: Dictionary = {}
 
func _ready() -> void:
	LowLvlNetworkHandler.on_peer_connected.connect(on_peer_connected)
	LowLvlNetworkHandler.one_peer_disconnected.connect(one_peer_disconnected)
	LowLvlNetworkHandler.one_server_packet.connect(one_server_packet)
 
func on_peer_connected(peer_id: int) -> void:
	peer_ids.append(peer_id)
	HostStatisticHandler.track_sent(IDAssignement.create(peer_id, peer_ids).encode())
	IDAssignement.create(peer_id, peer_ids).broadcast(LowLvlNetworkHandler.connection)
 
func one_peer_disconnected(peer_id: int) -> void:
	peer_ids.erase(peer_id)
	if lobby_players.has(peer_id):
		lobby_players.erase(peer_id)
		player_left_lobby.emit(peer_id)
		HostStatisticHandler.track_sent(PlayerLeft.create(peer_id).encode())
		PlayerLeft.create(peer_id).broadcast(LowLvlNetworkHandler.connection)
 
func one_server_packet(peer_id: int, data: PackedByteArray) -> void:
	var packet_type: int = data.decode_u8(0)
	match packet_type:
		PacketInfo.PACKET_TYPE.PLAYER_POSITION:
			handle_player_position.emit(peer_id, PlayerPosition.create_from_data(data))
		PacketInfo.PACKET_TYPE.LASER_SPAWN:
			_handle_laser_spawn(peer_id, data)
		PacketInfo.PACKET_TYPE.LASER_DESTROY:
			_handle_laser_destroy(data)
		PacketInfo.PACKET_TYPE.LOBBY_INFO:
			_handle_lobby_info(peer_id, data)
		PacketInfo.PACKET_TYPE.PLAYER_DEATH:
			var death := PlayerDeath.create_from_data(data)
			report_player_death(death.id)
		PacketInfo.PACKET_TYPE.PING:
			pass
		PacketInfo.PACKET_TYPE.PONG:
			pass
		PacketInfo.PACKET_TYPE.STAT_DUMP:
			pass
		_:
			push_error("Packet type with index ", data[0], " unhandled!")

func _handle_laser_spawn(peer_id: int, data: PackedByteArray) -> void:
	HostStatisticHandler.track_sent(LaserSpawn.create_from_data(data).encode())
	LaserSpawn.create_from_data(data).broadcast(LowLvlNetworkHandler.connection)
	laser_spawn_received.emit(LaserSpawn.create_from_data(data))
func _handle_laser_destroy(data: PackedByteArray) -> void:
	var ld := LaserDestroy.create_from_data(data)
	HostStatisticHandler.track_sent(LaserDestroy.create(ld.owner_id, ld.laser_id).encode())
	LaserDestroy.create(ld.owner_id, ld.laser_id).broadcast(LowLvlNetworkHandler.connection)
	laser_destroy_received.emit(ld.laser_id)
# ── Lobby ──────────────────────────────────────────────────────────────────
 
func _handle_lobby_info(peer_id: int, data: PackedByteArray) -> void:
	var info := LobbyInfo.create_from_data(data)
	var name := info.player_name.strip_edges()
	if name.is_empty():
		name = "Spieler_%d" % peer_id
	lobby_players[peer_id] = name
	player_joined_lobby.emit(peer_id, name)
	HostStatisticHandler.track_sent(LobbyState.create(lobby_players).encode())
	var peer : ENetPacketPeer = LowLvlNetworkHandler.client_peers.get(peer_id)
	if peer:
		LobbyState.create(lobby_players).send(peer)
	
	var join_packet := LobbyInfo.create(peer_id, name)
	join_packet.packet_type = PacketInfo.PACKET_TYPE.LOBBY_INFO
	HostStatisticHandler.track_sent(join_packet.encode())
	for pid in LowLvlNetworkHandler.client_peers:
		if pid == peer_id:
			continue
		join_packet.send(LowLvlNetworkHandler.client_peers[pid])
 
func start_game() -> void:
	if not LowLvlNetworkHandler.is_server:
		push_error("Nur der Server kann das Spiel starten!")
		return
	_alive_players.clear()
	for pid in lobby_players:
		_alive_players[pid] = true
	var gs := GameStart.create()
	map_seed = gs.map_seed
	HostStatisticHandler.track_sent(gs.encode())
	gs.broadcast(LowLvlNetworkHandler.connection)
	game_started.emit(map_seed)

# ── Tod & Sieg ─────────────────────────────────────────────────────────────
 
func report_player_death(victim_id: int) -> void:
	if not _alive_players.has(victim_id):
		return 
	_alive_players.erase(victim_id)
	HostStatisticHandler.track_sent(PlayerDeath.create(victim_id).encode())
	PlayerDeath.create(victim_id).broadcast(LowLvlNetworkHandler.connection)
	player_died.emit(victim_id)
	if _alive_players.size() == 1:
		var winner_id: int = _alive_players.keys()[0]
		var winner_name: String = lobby_players.get(winner_id, "Unbekannt")
		HostStatisticHandler.track_sent(GameOver.create(winner_id).encode())
		GameOver.create(winner_id).broadcast(LowLvlNetworkHandler.connection)
		game_over.emit(winner_name)
	elif _alive_players.is_empty():
		HostStatisticHandler.track_sent(GameOver.create(-1).encode())
		GameOver.create(-1).broadcast(LowLvlNetworkHandler.connection)
		game_over.emit("Niemand")
