## Server → alle Clients.
## Signalisiert dass das Spiel jetzt startet.
##
## Layout:
## [0]  packet_type  (u8)
class_name GameStart extends PacketInfo

static func create() -> GameStart:
	var info := GameStart.new()
	info.packet_type = PACKET_TYPE.GAME_START
	info.flag = ENetPacketPeer.FLAG_RELIABLE
	return info

static func create_from_data(data: PackedByteArray) -> GameStart:
	var info := GameStart.new()
	info.decode(data)
	return info

# encode() und decode() von PacketInfo reichen aus (nur 1 Byte)
