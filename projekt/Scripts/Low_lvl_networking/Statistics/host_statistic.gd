## host_statistic.gd
## ─────────────────────────────────────────────────────────────────────────────
## Server-seitige Netzwerkstatistik.
##
## Hängt sich automatisch in folgende Signale ein:
##   • LowLvlNetworkHandler.one_server_packet      → Empfangs-Zähler
##   • LowLvlNetworkHandler.on_peer_connected       → Verbindungs-Zähler
##   • LowLvlNetworkHandler.one_peer_disconnected   → Trennungs-Zähler
##   • ServerNetworkGlobals.player_joined_lobby     → Lobby-Eintritte
##   • ServerNetworkGlobals.player_left_lobby       → Lobby-Austritte
##   • ServerNetworkGlobals.player_died             → Todes-Ereignisse
##   • ServerNetworkGlobals.game_started            → Spielstart-Ereignisse
##   • ServerNetworkGlobals.game_over               → Spielende-Ereignisse
##
## Gesendete Bytes werden über den Patch-Punkt [method track_sent] erfasst.
## Rufe diese Methode auf, bevor du ein Paket über [PacketInfo.send] oder
## [PacketInfo.broadcast] abschickst, um eine vollständige Statistik zu erhalten.
##
## Empfohlene Einrichtung: Als Autoload unter dem Namen "HostStatistic" eintragen.
## Das Objekt initialisiert sich selbst nur, wenn [LowLvlNetworkHandler.is_server]
## zum Zeitpunkt von _ready() wahr ist.
## ─────────────────────────────────────────────────────────────────────────────
class_name HostStatistic extends NetworkStatistic


# ── Server-spezifische Zähler ─────────────────────────────────────────────────

## Anzahl erfolgreicher Peer-Verbindungen in dieser Session.
var total_peers_connected: int = 0

## Anzahl Peer-Trennungen in dieser Session.
var total_peers_disconnected: int = 0

## Anzahl Lobby-Eintritte (nach Namensregistrierung).
var total_lobby_joins: int = 0

## Anzahl Lobby-Austritte.
var total_lobby_leaves: int = 0

## Anzahl Spielereignisse: Tode.
var total_player_deaths: int = 0

## Anzahl gestarteter Spiele.
var total_games_started: int = 0

## Anzahl beendeter Spiele.
var total_games_over: int = 0

## Letzter Spielgewinner-Name (oder leer).
var last_winner: String = ""

## Peak: höchste gleichzeitige Spieleranzahl in der Lobby.
var peak_lobby_size: int = 0


# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	log_prefix = "[HOST-STAT]"
	# on_peer_connected feuert nur auf dem Server → garantiert richtige Rolle
	LowLvlNetworkHandler.on_peer_connected.connect(_init_as_host, CONNECT_ONE_SHOT)

func _init_as_host(first_peer_id: int) -> void:
	super._ready()
	_connect_signals()
	# Ersten Peer nachholen, da Signal schon gefeuert hat
	_on_peer_connected(first_peer_id)


# ── Signal-Verbindungen ───────────────────────────────────────────────────────

func _connect_signals() -> void:
	# Raw-Pakete zählen
	LowLvlNetworkHandler.one_server_packet.connect(_on_server_packet)

	# Verbindungs-Events
	LowLvlNetworkHandler.on_peer_connected.connect(_on_peer_connected)
	LowLvlNetworkHandler.one_peer_disconnected.connect(_on_peer_disconnected)

	# Lobby-Events
	ServerNetworkGlobals.player_joined_lobby.connect(_on_player_joined)
	ServerNetworkGlobals.player_left_lobby.connect(_on_player_left)

	# Spiel-Events
	ServerNetworkGlobals.player_died.connect(_on_player_died)
	ServerNetworkGlobals.game_started.connect(_on_game_started)
	ServerNetworkGlobals.game_over.connect(_on_game_over)

	_log_header("Signale verbunden – warte auf Clients …")


# ── Öffentliche API ───────────────────────────────────────────────────────────

## Manuell aufrufen, bevor ein Paket gesendet wird, um gesendete Bytes zu erfassen.
## Beispiel:
##   HostStatistic.track_sent(packet.encode())
##   packet.send(peer)
func track_sent(data: PackedByteArray) -> void:
	if data.is_empty():
		return
	_count_sent(data.decode_u8(0), data.size())


## Gibt den vollständigen Statistik-Report in der Konsole aus.
## Überschreibt die Basisklassen-Methode um server-spezifische Felder anzuhängen.
func dump() -> void:
	_log_separator()
	_log_header("HOST-Statistik  (Laufzeit: %.1fs)" \
		% (Time.get_ticks_msec() / 1000.0 - _session_start))

	# Verbindungsübersicht
	_log_line("Peers verbunden (gesamt)  : %d" % total_peers_connected)
	_log_line("Peers getrennt  (gesamt)  : %d" % total_peers_disconnected)
	_log_line("Aktive Clients            : %d" \
		% LowLvlNetworkHandler.client_peers.size())
	_log_line("Peak Lobby-Größe          : %d" % peak_lobby_size)
	_log_line("")

	# Lobby-Übersicht
	_log_line("Lobby-Eintritte           : %d" % total_lobby_joins)
	_log_line("Lobby-Austritte           : %d" % total_lobby_leaves)
	_log_line("")

	# Spiel-Ereignisse
	_log_line("Spiele gestartet          : %d" % total_games_started)
	_log_line("Spiele beendet            : %d" % total_games_over)
	_log_line("Spielertode               : %d" % total_player_deaths)
	if not last_winner.is_empty():
		_log_line("Letzter Sieger            : %s" % last_winner)
	_log_line("")

	# Paket-Tabelle (aus Basisklasse)
	_dump_packet_table()
	_log_separator()


# ── Signal-Handler ────────────────────────────────────────────────────────────

func _on_server_packet(_peer_id: int, data: PackedByteArray) -> void:
	_count_received(data)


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
