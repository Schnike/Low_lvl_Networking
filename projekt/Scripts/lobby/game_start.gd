
class_name GameStart extends PacketInfo

var map_seed: int

static func create() -> GameStart:
	var info := GameStart.new()
	info.packet_type = PACKET_TYPE.GAME_START
	info.flag = ENetPacketPeer.FLAG_RELIABLE
	info.map_seed = randi()  # Server würfelt den Seed
	return info

static func create_from_data(data: PackedByteArray) -> GameStart:
	var info := GameStart.new()
	info.decode(data)
	return info

func encode() -> PackedByteArray:
	var data := super.encode()
	data.resize(5)
	data.encode_u32(1, map_seed)
	return data

func decode(data: PackedByteArray) -> void:
	super.decode(data)
	map_seed = data.decode_u32(1)
