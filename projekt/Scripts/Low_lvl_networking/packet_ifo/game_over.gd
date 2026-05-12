class_name GameOver extends PacketInfo
 
var winner_id: int
 
static func create(winner_id: int) -> GameOver:
	var info := GameOver.new()
	info.packet_type = PACKET_TYPE.GAME_OVER
	info.flag = ENetPacketPeer.FLAG_RELIABLE
	info.winner_id = winner_id
	return info
 
static func create_from_data(data: PackedByteArray) -> GameOver:
	var info := GameOver.new()
	info.decode(data)
	return info
 
func encode() -> PackedByteArray:
	var data := super.encode()
	data.resize(2)
	data.encode_u8(1, winner_id)
	return data
 
func decode(data: PackedByteArray) -> void:
	super.decode(data)
	winner_id = data.decode_u8(1)
 
