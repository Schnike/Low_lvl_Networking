## network_statistic.gd
## ─────────────────────────────────────────────────────────────────────────────
## Basisklasse für Netzwerkstatistiken.
##
## Hält gemeinsam genutzte Zähler und Hilfsmethoden, die sowohl von
## [HostStatistic] (Server-Seite) als auch von [PeerStatistic] (Client-Seite)
## geerbt werden.
##
## Verwendung als Autoload empfohlen – die abgeleiteten Klassen registrieren
## sich selbst bei den entsprechenden Signalen.
## ─────────────────────────────────────────────────────────────────────────────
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
	_log_separator()


## Setzt alle Zähler auf 0 zurück.
func reset() -> void:
	_packets_received.clear()
	_packets_sent.clear()
	_bytes_received = 0
	_bytes_sent     = 0
	_session_start  = Time.get_ticks_msec() / 1000.0
	_log_header("Zähler zurückgesetzt")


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
