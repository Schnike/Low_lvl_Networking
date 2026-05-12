class_name LaserSpawn extends PacketInfo

var owner_id: int
var position: Vector2
var rotation: float


static func create(owner_id: int, position: Vector2, rotation: float) -> LaserSpawn:
	var info := LaserSpawn.new()
	info.packet_type = PACKET_TYPE.LASER_SPAWN
	info.flag = ENetPacketPeer.FLAG_RELIABLE
	info.owner_id = owner_id
	info.position = position
	info.rotation = rotation
	return info

static func create_from_data(data: PackedByteArray) -> LaserSpawn:
	var info := LaserSpawn.new()
	info.decode(data)
	return info

func encode() -> PackedByteArray:
	var data := super.encode()
	data.resize(14)
	data.encode_u8(1, owner_id)
	data.encode_float(2, position.x)
	data.encode_float(6, position.y)
	data.encode_float(10, rotation)
	return data

func decode(data: PackedByteArray) -> void:
	super.decode(data)
	owner_id = data.decode_u8(1)
	position = Vector2(data.decode_float(2), data.decode_float(6))
	rotation = data.decode_float(10)
