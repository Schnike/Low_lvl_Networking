class_name NetworkStatistic extends Node


# ── Konfiguration ─────────────────────────────────────────────────────────────

## Sekunden zwischen automatischen Log-Ausgaben (0 = deaktiviert).
@export var log_interval: float = 10.0

## Präfix, der jeder Log-Zeile vorangestellt wird.
@export var log_prefix: String = "[NET]"


# ── Interne Zähler ────────────────────────────────────────────────────────────

## Empfangene Pakete pro PACKET_TYPE  →  { typ_index: int → anzahl: int }
var _packets_received: Dictionary = {}

## Gesendete Pakete pro PACKET_TYPE  →  { typ_index: int → anzahl: int }
var _packets_sent: Dictionary = {}

## Empfangene Bytes insgesamt.
var _bytes_received: int = 0

## Gesendete Bytes insgesamt.
var _bytes_sent: int = 0

## Zeitstempel des Starts (Engine-Zeit in Sekunden).
var _session_start: float = 0.0

## Interner Countdown für den automatischen Log-Timer.
var _log_timer: float = 0.0


# ── Ping / RTT ────────────────────────────────────────────────────────────────

## Letzter gemessener Round-Trip-Time in Millisekunden (−1 = noch keine Messung).
var last_rtt_ms: float = -1.0

## Durchschnittliche RTT über alle bisherigen Messungen.
var avg_rtt_ms: float = -1.0

## Minimale gemessene RTT.
var min_rtt_ms: float = INF

## Maximale gemessene RTT.
var max_rtt_ms: float = -1.0

## Anzahl abgeschlossener RTT-Messungen.
var ping_count: int = 0

## Interner Sendezeitstempel (msec) für die laufende Messung.
var _ping_send_time: int = 0

## true, solange auf eine Pong-Antwort gewartet wird.
var _ping_pending: bool = false

## Anzahl Pings, auf die kein Pong innerhalb des Timeouts kam.
var ping_lost: int = 0
## Timeout (ms), nach dem ein unbeantworteter Ping als verloren gilt.
const PING_TIMEOUT_MS: int = 2000

var enet_sent_bytes: int   = 0

var enet_recv_bytes: int   = 0

var enet_sent_packets: int = 0

var enet_recv_packets: int = 0

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _ready() -> void:
	_session_start = Time.get_ticks_msec() / 1000.0
	_log_timer     = log_interval
	_log_header("Statistik gestartet")


func _process(delta: float) -> void:
	if log_interval <= 0.0:
		return
	_log_timer -= delta
	if _log_timer <= 0.0:
		_log_timer = log_interval
		dump()


# ── Öffentliche API ───────────────────────────────────────────────────────────

## Gibt alle aktuellen Statistiken formatiert in der Konsole aus.
## Kann jederzeit manuell aufgerufen werden.
func dump() -> void:
	_log_separator()
	_log_header("Statistik-Dump  (Laufzeit: %.1fs)" \
		% (Time.get_ticks_msec() / 1000.0 - _session_start))
	_dump_packet_table()
	_dump_rtt_stats()
	_log_separator()


## Setzt alle Zähler auf 0 zurück.
func reset() -> void:
	_packets_received.clear()
	_packets_sent.clear()
	_bytes_received = 0
	_bytes_sent     = 0
	_session_start  = Time.get_ticks_msec() / 1000.0
	last_rtt_ms     = -1.0
	avg_rtt_ms      = -1.0
	min_rtt_ms      = INF
	max_rtt_ms      = -1.0
	ping_count      = 0
	ping_lost = 0
	_ping_pending   = false
	_log_header("Zähler zurückgesetzt")


# ── Ping-Helfer (intern) ──────────────────────────────────────────────────────

## Startet eine Ping-Messung. Gibt den Sendezeitstempel zurück,
## der als Payload ins Ping-Paket kodiert werden soll.
## Aufruf: nur auf Client-Seite (PeerStatistic).
func _start_ping() -> int:
	if _ping_pending:
		return _ping_send_time  # Vorherigen Ping noch abwarten
	_ping_send_time = Time.get_ticks_msec()
	_ping_pending   = true
	return _ping_send_time


## Verarbeitet eine empfangene Pong-Antwort und berechnet die RTT.
## send_timestamp: der Wert, der ursprünglich per _start_ping() zurückgegeben wurde.
## Aufruf: nur auf Client-Seite (PeerStatistic), wenn Pong empfangen.
func _finish_ping(send_timestamp: int) -> void:
	if not _ping_pending:
		return
	var rtt: float = float(Time.get_ticks_msec() - send_timestamp)
	_ping_pending = false
	last_rtt_ms   = rtt
	ping_count   += 1

	# Statistik aktualisieren
	if rtt < min_rtt_ms:
		min_rtt_ms = rtt
	if rtt > max_rtt_ms:
		max_rtt_ms = rtt
	# Gleitender Durchschnitt
	if avg_rtt_ms < 0.0:
		avg_rtt_ms = rtt
	else:
		avg_rtt_ms = avg_rtt_ms + (rtt - avg_rtt_ms) / float(ping_count)

	_log_header("RTT: %.1f ms  (Ø %.1f ms, min %.1f ms, max %.1f ms)" \
		% [last_rtt_ms, avg_rtt_ms, min_rtt_ms, max_rtt_ms])

## Liest die seit dem letzten Aufruf angefallenen ENet-Transportwerte aus
## (pop_statistic() setzt die internen Zähler dabei zurück) und summiert sie auf.
func _poll_enet_stats(conn: ENetConnection) -> void:
	if conn == null:
		return
	enet_sent_bytes   += int(conn.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA))
	enet_recv_bytes   += int(conn.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA))
	enet_sent_packets += int(conn.pop_statistic(ENetConnection.HOST_TOTAL_SENT_PACKETS))
	enet_recv_packets += int(conn.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_PACKETS))

func _dump_enet_stats() -> void:
	_log_line("")
	_log_line("ENet gesendet  : %s  (%d UDP-Pakete)" \
		% [_format_bytes(enet_sent_bytes), enet_sent_packets])
	_log_line("ENet empfangen : %s  (%d UDP-Pakete)" \
		% [_format_bytes(enet_recv_bytes), enet_recv_packets])

## Verwirft einen unbeantworteten Ping, damit ein verlorenes Pong
## das Pingen nicht dauerhaft blockiert.
func _check_ping_timeout() -> void:
	if _ping_pending and (Time.get_ticks_msec() - _ping_send_time) > PING_TIMEOUT_MS:
		_ping_pending = false
		ping_lost += 1
		_log_header("Ping ohne Antwort (Timeout) – verworfen (verloren gesamt: %d)" % ping_lost)
		
# ── Interne Zähl-Helfer ───────────────────────────────────────────────────────

## Registriert ein empfangenes Rohpaket (PackedByteArray).
func _count_received(data: PackedByteArray) -> void:
	_bytes_received += data.size()
	var type_idx: int = data.decode_u8(0) if data.size() > 0 else -1
	_packets_received[type_idx] = _packets_received.get(type_idx, 0) + 1


## Registriert ein gesendetes Paket anhand seines Typs und der Byte-Größe.
func _count_sent(packet_type_idx: int, byte_size: int) -> void:
	_bytes_sent += byte_size
	_packets_sent[packet_type_idx] = _packets_sent.get(packet_type_idx, 0) + 1


# ── Log-Ausgabe ───────────────────────────────────────────────────────────────

## Gibt eine formatierte Tabelle aller Paket-Zähler aus.
func _dump_packet_table() -> void:
	var header := "%-20s %10s %10s" % ["Pakettyp", "Empfangen", "Gesendet"]
	_log_line(header)
	_log_line("-".repeat(44))

	# Alle bekannten Typen aus dem Enum durchlaufen
	for key in PacketInfo.PACKET_TYPE.keys():
		var idx: int   = PacketInfo.PACKET_TYPE[key]
		var rx: int    = _packets_received.get(idx, 0)
		var tx: int    = _packets_sent.get(idx, 0)
		if rx == 0 and tx == 0:
			continue  # Ungenutzte Typen überspringen
		_log_line("%-20s %10d %10d" % [key, rx, tx])

	_log_line("-".repeat(44))
	_log_line("%-20s %10s %10s" % \
		["Bytes gesamt", _format_bytes(_bytes_received), _format_bytes(_bytes_sent)])


## Gibt die RTT-Statistik aus (wird in dump() automatisch angehängt).
func _dump_rtt_stats() -> void:
	_log_line("")
	if ping_count == 0:
		_log_line("RTT                  : noch keine Messung")
		return
	_log_line("RTT Messungen        : %d" % ping_count)
	_log_line("RTT letzte           : %.1f ms" % last_rtt_ms)
	_log_line("RTT Durchschnitt     : %.1f ms" % avg_rtt_ms)
	_log_line("RTT Minimum          : %.1f ms" % min_rtt_ms)
	_log_line("RTT Maximum          : %.1f ms" % max_rtt_ms)
	_log_line("RTT verlorene Pings       : %d" % ping_lost)


func _log_header(msg: String) -> void:
	print("%s ── %s" % [log_prefix, msg])


func _log_line(msg: String) -> void:
	print("%s    %s" % [log_prefix, msg])


func _log_separator() -> void:
	print("%s %s" % [log_prefix, "═".repeat(48)])


## Wandelt eine Byte-Zahl in eine lesbare Einheit um (B / KB / MB).
static func _format_bytes(b: int) -> String:
	if b < 1024:
		return "%d B" % b
	elif b < 1024 * 1024:
		return "%.1f KB" % (b / 1024.0)
	else:
		return "%.2f MB" % (b / (1024.0 * 1024.0))
