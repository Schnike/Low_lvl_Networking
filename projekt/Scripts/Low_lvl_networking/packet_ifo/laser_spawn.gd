class_name LaserSpawn extends PacketInfo

var owner_id: int
var laser_id: int
var position: Vector2
var rotation: float


static func create(owner_id: int, laser_id: int, position: Vector2, rotation: float) -> LaserSpawn:
	var info := LaserSpawn.new()
	info.packet_type = PACKET_TYPE.LASER_SPAWN
	info.flag = ENetPacketPeer.FLAG_RELIABLE
	info.owner_id = owner_id
	info.laser_id = laser_id
	info.position = position
	info.rotation = rotation
	return info

static func create_from_data(data: PackedByteArray) -> LaserSpawn:
	var info := LaserSpawn.new()
	info.decode(data)
	return info

func encode() -> PackedByteArray:
	var data := super.encode()
	data.resize(15)
	data.encode_u8(1, owner_id)
	data.encode_u8(2, laser_id)   # NEU
	data.encode_float(3, position.x)
	data.encode_float(7, position.y)
	data.encode_float(11, rotation)
	return data

func decode(data: PackedByteArray) -> void:
	super.decode(data)
	owner_id = data.decode_u8(1)
	laser_id = data.decode_u8(2)   # NEU
	position = Vector2(data.decode_float(3), data.decode_float(7))
	rotation = data.decode_float(11)
