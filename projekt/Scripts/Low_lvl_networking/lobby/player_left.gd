## Server → alle Clients.
## Wird gesendet wenn ein Spieler die Verbindung trennt.
##
## Layout:
## [0]  packet_type  (u8)
## [1]  peer_id      (u8)
class_name PlayerLeft extends PacketInfo

var peer_id: int

static func create(id: int) -> PlayerLeft:
	var info := PlayerLeft.new()
	info.packet_type = PACKET_TYPE.PLAYER_LEFT
	info.flag = ENetPacketPeer.FLAG_RELIABLE
	info.peer_id = id
	return info

static func create_from_data(data: PackedByteArray) -> PlayerLeft:
	var info := PlayerLeft.new()
	info.decode(data)
	return info

func encode() -> PackedByteArray:
	var data: PackedByteArray = super.encode()
	data.append(peer_id)
	return data

func decode(data: PackedByteArray) -> void:
	super.decode(data)
	peer_id = data.decode_u8(1)
