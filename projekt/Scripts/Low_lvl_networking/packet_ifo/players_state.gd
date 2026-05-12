## Server → neu verbundener Client.
## Enthält alle aktuell in der Lobby registrierten Spieler.
##
## Layout:
## [0]            packet_type   (u8)
## [1]            player_count  (u8)
## pro Spieler:
##   [offset]     peer_id       (u8)
##   [offset+1]   name_length   (u8)
##   [offset+2..]  name         (UTF-8, name_length Bytes)
class_name PlayersState extends PacketInfo

## Dictionary[int, String]  →  peer_id → player_name
var players: Dictionary = {}

static func create(game_players: Dictionary) -> PlayersState:
	var info := PlayersState.new()
	info.packet_type = PACKET_TYPE.PLAYERS_STATE
	info.flag = ENetPacketPeer.FLAG_RELIABLE
	info.players = game_players.duplicate()
	return info

static func create_from_data(data: PackedByteArray) -> PlayersState:
	var info := PlayersState.new()
	info.decode(data)
	return info

func encode() -> PackedByteArray:
	var data: PackedByteArray = super.encode()
	data.append(players.size())
	for pid in players:
		var name_bytes: PackedByteArray = players[pid].to_utf8_buffer()
		data.append(pid)
		data.append(name_bytes.size())
		data.append_array(name_bytes)
	return data

func decode(data: PackedByteArray) -> void:
	super.decode(data)
	var count: int = data.decode_u8(1)
	var offset: int = 2
	for i in count:
		var pid: int      = data.decode_u8(offset)
		var name_len: int = data.decode_u8(offset + 1)
		var name: String  = data.slice(offset + 2, offset + 2 + name_len).get_string_from_utf8()
		players[pid] = name
		offset += 2 + name_len
