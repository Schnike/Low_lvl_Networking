## peer_statistic.gd
## ─────────────────────────────────────────────────────────────────────────────
## Client-seitige Netzwerkstatistik.
##
## Hängt sich automatisch in folgende Signale ein:
##   • LowLvlNetworkHandler.on_client_packet         → Empfangs-Zähler + Pong-Erkennung
##   • LowLvlNetworkHandler.one_connected_to_server  → Verbindungs-Event
##   • LowLvlNetworkHandler.one_disconnected_from_server → Trennungs-Event
##   • ClientNetworkGlobales.player_joined_lobby     → Lobby-Eintritte
##   • ClientNetworkGlobales.player_left_lobby       → Lobby-Austritte
##   • ClientNetworkGlobales.player_died             → Todes-Ereignisse
##   • ClientNetworkGlobales.game_over               → Spielende
##   • ClientNetworkGlobales.game_start_received     → Spielstart
##
## Ping/RTT:
##   send_ping() schickt ein PING-Paket an den Server.
##   Der Server muss es mit einem PONG-Paket beantworten (siehe HostStatistic).
##   Die RTT wird automatisch in dump() mit ausgegeben.
##
##   Automatisches Pingen: @export var ping_interval (Sekunden, 0 = deaktiviert)
##
## Empfohlene Einrichtung: Als Autoload unter dem Namen "PeerStatistic" eintragen.
## ─────────────────────────────────────────────────────────────────────────────
class_name PeerStatistic extends NetworkStatistic


# ── Ping-Konfiguration ────────────────────────────────────────────────────────

## Sekunden zwischen automatischen Ping-Aussendungen (0 = deaktiviert).
@export var ping_interval: float = 5.0

## Interner Ping-Timer.
var _ping_timer: float = 0.0


# ── Client-spezifische Zähler ─────────────────────────────────────────────────

## true, solange eine aktive Server-Verbindung besteht.
var is_connected: bool = false

## Zeitstempel der letzten Verbindung (Engine-Sekunden).
var connected_at: float = 0.0

## Gesamte Verbindungszeit in Sekunden (über alle Reconnects aufsummiert).
var total_connected_seconds: float = 0.0

## Anzahl erfolgreicher Verbindungen zum Server.
var total_connects: int = 0

## Anzahl Trennungen vom Server.
var total_disconnects: int = 0

## Anzahl Spielertode, die dieser Client mitbekommen hat (inkl. eigener Tod).
var total_player_deaths_seen: int = 0

## Anzahl Spiele, an denen der Client teilgenommen hat.
var total_games_joined: int = 0

## Anzahl Spielende-Ereignisse die empfangen wurden.
var total_games_over: int = 0

## Letzter bekanntgegebener Sieger.
var last_winner: String = ""

## Eigene Peer-ID des Clients (−1 bis zur ID-Zuweisung).
var local_peer_id: int = -1


# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	log_prefix = "[PEER-STAT]"
	LowLvlNetworkHandler.one_connected_to_server.connect(_init_as_peer, CONNECT_ONE_SHOT)

func _init_as_peer() -> void:
	super._ready()
	_connect_signals()
	_on_connected()
	# Ping-Timer starten
	if ping_interval > 0.0:
		_ping_timer = ping_interval


func _process(delta: float) -> void:
	if is_connected:
		total_connected_seconds += delta

		# Automatisches Pingen
		if ping_interval > 0.0:
			_ping_timer -= delta
			if _ping_timer <= 0.0:
				_ping_timer = ping_interval
				send_ping()

	if log_interval > 0.0:
		_log_timer -= delta
		if _log_timer <= 0.0:
			_log_timer = log_interval
			dump()


# ── Signal-Verbindungen ───────────────────────────────────────────────────────

func _connect_signals() -> void:
	LowLvlNetworkHandler.on_client_packet.connect(_on_client_packet)
	LowLvlNetworkHandler.one_connected_to_server.connect(_on_connected)
	LowLvlNetworkHandler.one_disconnected_from_server.connect(_on_disconnected)
	ClientNetworkGlobales.player_joined_lobby.connect(_on_player_joined)
	ClientNetworkGlobales.player_left_lobby.connect(_on_player_left)
	ClientNetworkGlobales.player_died.connect(_on_player_died)
	ClientNetworkGlobales.game_start_received.connect(_on_game_start)
	ClientNetworkGlobales.game_over.connect(_on_game_over)
	ClientNetworkGlobales.handle_local_id_assignment.connect(_on_id_assigned)
	_log_header("Signale verbunden – warte auf Verbindung …")


# ── Öffentliche API ───────────────────────────────────────────────────────────

## Manuell aufrufen, bevor ein Paket gesendet wird.
func track_sent(data: PackedByteArray) -> void:
	if data.is_empty():
		return
	_count_sent(data.decode_u8(0), data.size())


## Sendet ein Ping-Paket an den Server und startet die RTT-Messung.
## Wird automatisch aufgerufen wenn ping_interval > 0.
func send_ping() -> void:
	if not is_connected or _ping_pending:
		return
	var timestamp: int = _start_ping()
	# Ping-Paket: [PACKET_TYPE.PING (1 Byte)] + [timestamp (8 Bytes)]
	var buf := PackedByteArray()
	buf.resize(9)
	buf.encode_u8(0, PacketInfo.PACKET_TYPE.PING)
	buf.encode_s64(1, timestamp)
	track_sent(buf)
	LowLvlNetworkHandler.server_peer.send(0, buf, ENetPacketPeer.FLAG_UNSEQUENCED)


## Gibt den vollständigen Statistik-Report in der Konsole aus.
func dump() -> void:
	_log_separator()
	_log_header("PEER-Statistik  (Laufzeit: %.1fs)" \
		% (Time.get_ticks_msec() / 1000.0 - _session_start))

	_log_line("Eigene Peer-ID            : %s" \
		% (str(local_peer_id) if local_peer_id != -1 else "—"))
	_log_line("Status                    : %s" \
		% ("Verbunden" if is_connected else "Getrennt"))
	_log_line("Verbindungen              : %d" % total_connects)
	_log_line("Trennungen                : %d" % total_disconnects)
	_log_line("Verbindungszeit gesamt    : %.1fs" % total_connected_seconds)
	_log_line("")

	var lobby_size: int = ClientNetworkGlobales.lobby_players.size()
	_log_line("Spieler in Lobby          : %d" % lobby_size)
	_log_line("")

	_log_line("Spiele beigetreten        : %d" % total_games_joined)
	_log_line("Spiele beendet            : %d" % total_games_over)
	_log_line("Beobachtete Spielertode   : %d" % total_player_deaths_seen)
	if not last_winner.is_empty():
		_log_line("Letzter Sieger            : %s" % last_winner)
	_log_line("")

	_dump_packet_table()
	_dump_rtt_stats()
	_log_separator()


# ── Signal-Handler ────────────────────────────────────────────────────────────

func _on_client_packet(data: PackedByteArray) -> void:
	_count_received(data)
	# Pong erkennen: PACKET_TYPE.PONG + 8-Byte-Timestamp
	if data.size() >= 9 and data.decode_u8(0) == PacketInfo.PACKET_TYPE.PONG:
		var ts: int = data.decode_s64(1)
		_finish_ping(ts)


func _on_connected() -> void:
	is_connected  = true
	connected_at  = Time.get_ticks_msec() / 1000.0
	total_connects += 1
	_ping_timer = ping_interval
	_log_header("Verbunden mit Server  (Verbindung #%d)" % total_connects)


func _on_disconnected() -> void:
	is_connected = false
	total_disconnects += 1
	_log_header("Verbindung getrennt  (Verbindung #%d)" % total_disconnects)


func _on_id_assigned(assigned_id: int) -> void:
	local_peer_id = assigned_id
	_log_header("Peer-ID zugewiesen: %d" % assigned_id)


func _on_player_joined(peer_id: int, player_name: String) -> void:
	var lobby_size: int = ClientNetworkGlobales.lobby_players.size()
	_log_header("Lobby +  \"%s\" (ID %d)  –  %d Spieler" \
		% [player_name, peer_id, lobby_size])


func _on_player_left(peer_id: int) -> void:
	var lobby_size: int = ClientNetworkGlobales.lobby_players.size()
	_log_header("Lobby -  ID %d verlassen  –  %d Spieler" \
		% [peer_id, lobby_size])


func _on_player_died(peer_id: int) -> void:
	total_player_deaths_seen += 1
	var player_name: String = ClientNetworkGlobales.lobby_players.get(peer_id, "ID %d" % peer_id)
	var own_death: String   = "  ← EIGENER TOD" if peer_id == local_peer_id else ""
	_log_header("Tod: \"%s\" (ID %d)%s" % [player_name, peer_id, own_death])


func _on_game_start(_map_seed: int = 0) -> void:
	total_games_joined += 1
	_log_header("Spiel gestartet  (Beitritt #%d)" % total_games_joined)


func _on_game_over(winner_name: String) -> void:
	total_games_over += 1
	last_winner = winner_name
	if winner_name == "Niemand":
		_log_header("Spiel beendet  →  Unentschieden")
	else:
		_log_header("Spiel beendet  →  Sieger: \"%s\"" % winner_name)
