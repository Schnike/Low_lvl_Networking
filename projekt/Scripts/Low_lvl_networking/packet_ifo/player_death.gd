class_name  PlayerDeath extends PacketInfo

var id: int
var position: Vector2
var rotation: float

static func create(id: int) -> PlayerDeath:
	var info: PlayerDeath = PlayerDeath.new()
	info.packet_type = PACKET_TYPE.PLAYER_DEATH
	info.flag = ENetPacketPeer.FLAG_UNSEQUENCED
	info.id = id
	return info
	
static func create_from_data(data: PackedByteArray) -> PlayerDeath:
	var info: PlayerDeath = PlayerDeath.new()
	info.decode(data)
	return info
	
func encode() -> PackedByteArray:
	var data: PackedByteArray = super.encode()
	data.resize(2)
	data.encode_u8(1, id)
	return data
	
func decode(data: PackedByteArray) -> void:
	super.decode(data)
	id = data.decode_u8(1)
