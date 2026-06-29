class_name HostStatistic extends NetworkStatistic


# ── Server-spezifische Zähler ─────────────────────────────────────────────────

var total_peers_connected: int    = 0
var total_peers_disconnected: int = 0
var total_lobby_joins: int        = 0
var total_lobby_leaves: int       = 0
var total_player_deaths: int      = 0
var total_games_started: int      = 0
var total_games_over: int         = 0
var last_winner: String           = ""
var peak_lobby_size: int          = 0


# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	log_prefix = "[HOST-STAT]"
	LowLvlNetworkHandler.on_peer_connected.connect(_init_as_host, CONNECT_ONE_SHOT)

func _init_as_host(first_peer_id: int) -> void:
	super._ready()
	_connect_signals()
	_on_peer_connected(first_peer_id)

func _input(event: InputEvent) -> void:
	if not LowLvlNetworkHandler.is_server:
		return
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_F9:
		_trigger_synced_dump()


func _trigger_synced_dump() -> void:
	var buf := PackedByteArray()
	buf.resize(1)
	buf.encode_u8(0, PacketInfo.PACKET_TYPE.STAT_DUMP)
	track_sent(buf)
	LowLvlNetworkHandler.connection.broadcast(0, buf, ENetPacketPeer.FLAG_RELIABLE)
	_log_header("──────── SYNCHRONER DUMP (F9) ────────")
	dump()
# ── Signal-Verbindungen ───────────────────────────────────────────────────────

func _connect_signals() -> void:
	LowLvlNetworkHandler.one_server_packet.connect(_on_server_packet)
	LowLvlNetworkHandler.on_peer_connected.connect(_on_peer_connected)
	LowLvlNetworkHandler.one_peer_disconnected.connect(_on_peer_disconnected)
	ServerNetworkGlobals.player_joined_lobby.connect(_on_player_joined)
	ServerNetworkGlobals.player_left_lobby.connect(_on_player_left)
	ServerNetworkGlobals.player_died.connect(_on_player_died)
	ServerNetworkGlobals.game_started.connect(_on_game_started)
	ServerNetworkGlobals.game_over.connect(_on_game_over)
	_log_header("Signale verbunden – warte auf Clients …")


# ── Öffentliche API ───────────────────────────────────────────────────────────

func track_sent(data: PackedByteArray) -> void:
	if data.is_empty():
		return
	_count_sent(data.decode_u8(0), data.size())


func dump() -> void:
	_log_separator()
	_log_header("HOST-Statistik  (Laufzeit: %.1fs)" \
		% (Time.get_ticks_msec() / 1000.0 - _session_start))

	_log_line("Peers verbunden (gesamt)  : %d" % total_peers_connected)
	_log_line("Peers getrennt  (gesamt)  : %d" % total_peers_disconnected)
	_log_line("Aktive Clients            : %d" \
		% LowLvlNetworkHandler.client_peers.size())
	_log_line("Peak Lobby-Größe          : %d" % peak_lobby_size)
	_log_line("")
	_log_line("Lobby-Eintritte           : %d" % total_lobby_joins)
	_log_line("Lobby-Austritte           : %d" % total_lobby_leaves)
	_log_line("")
	_log_line("Spiele gestartet          : %d" % total_games_started)
	_log_line("Spiele beendet            : %d" % total_games_over)
	_log_line("Spielertode               : %d" % total_player_deaths)
	if not last_winner.is_empty():
		_log_line("Letzter Sieger            : %s" % last_winner)
	_log_line("")
	_poll_enet_stats(LowLvlNetworkHandler.connection)
	_dump_enet_stats()
	_dump_packet_table()
	_log_separator()


# ── Signal-Handler ────────────────────────────────────────────────────────────

func _on_server_packet(peer_id: int, data: PackedByteArray) -> void:
	_count_received(data)
	# Ping-Paket erkennen und sofort mit Pong antworten
	if data.size() >= 9 and data.decode_u8(0) == PacketInfo.PACKET_TYPE.PING:
		_send_pong(peer_id, data.decode_s64(1))


## Sendet ein Pong-Paket mit dem originalen Timestamp zurück an den Client.
func _send_pong(peer_id: int, original_timestamp: int) -> void:
	var peer: ENetPacketPeer = LowLvlNetworkHandler.client_peers.get(peer_id)
	if peer == null:
		return
	var buf := PackedByteArray()
	buf.resize(9)
	buf.encode_u8(0, PacketInfo.PACKET_TYPE.PONG)
	buf.encode_s64(1, original_timestamp)
	track_sent(buf)
	peer.send(0, buf, ENetPacketPeer.FLAG_RELIABLE)


func _on_peer_connected(peer_id: int) -> void:
	total_peers_connected += 1
	_log_header("Peer verbunden   → ID %d  (gesamt: %d)" \
		% [peer_id, total_peers_connected])


func _on_peer_disconnected(peer_id: int) -> void:
	total_peers_disconnected += 1
	_log_header("Peer getrennt    → ID %d  (gesamt getrennt: %d)" \
		% [peer_id, total_peers_disconnected])


func _on_player_joined(peer_id: int, player_name: String) -> void:
	total_lobby_joins += 1
	var current_size: int = ServerNetworkGlobals.lobby_players.size()
	if current_size > peak_lobby_size:
		peak_lobby_size = current_size
	_log_header("Lobby +  \"%s\" (ID %d)  –  %d Spieler in Lobby" \
		% [player_name, peer_id, current_size])


func _on_player_left(peer_id: int) -> void:
	total_lobby_leaves += 1
	_log_header("Lobby -  ID %d verlassen  –  %d Spieler in Lobby" \
		% [peer_id, ServerNetworkGlobals.lobby_players.size()])


func _on_player_died(peer_id: int) -> void:
	total_player_deaths += 1
	var player_name: String = ServerNetworkGlobals.lobby_players.get(peer_id, "ID %d" % peer_id)
	_log_header("Tod: \"%s\" (ID %d)  –  %d Spieler noch am Leben" \
		% [player_name, peer_id, ServerNetworkGlobals._alive_players.size()])


func _on_game_started(map_seed: int) -> void:
	total_games_started += 1
	_log_header("Spiel gestartet  (Seed: %d, Spieler: %d)" \
		% [map_seed, ServerNetworkGlobals.lobby_players.size()])


func _on_game_over(winner_name: String) -> void:
	total_games_over += 1
	last_winner = winner_name
	if winner_name == "Niemand":
		_log_header("Spiel beendet  →  Unentschieden")
	else:
		_log_header("Spiel beendet  →  Sieger: \"%s\"" % winner_name)
