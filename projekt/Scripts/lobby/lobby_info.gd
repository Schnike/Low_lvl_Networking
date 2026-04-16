## Client → Server direkt nach dem Verbinden.
## Überträgt den Spielernamen damit der Server ihn in der Lobby registrieren kann.
##
## Layout:
## [0]      packet_type  (u8)
## [1..N]   name         (UTF-8)
class_name LobbyInfo extends PacketInfo

var player_name: String
var peer_id: int  

static func create(id: int, name: String) -> LobbyInfo:
	var info := LobbyInfo.new()
	info.packet_type = PACKET_TYPE.LOBBY_INFO
	info.flag = ENetPacketPeer.FLAG_RELIABLE
	info.peer_id = id
	info.player_name = name
	return info

static func create_from_data(data: PackedByteArray) -> LobbyInfo:
	var info := LobbyInfo.new()
	info.decode(data)
	return info

func encode() -> PackedByteArray:
	var data: PackedByteArray = super.encode()
	data.append(peer_id)          # Byte[1] = peer_id
	data.append_array(player_name.to_utf8_buffer()) # Byte[2..] = name
	return data

func decode(data: PackedByteArray) -> void:
	super.decode(data)
	peer_id = data.decode_u8(1)
	player_name = data.slice(2).get_string_from_utf8()
