class_name LaserDestroy extends PacketInfo
 
var owner_id: int
var laser_id: int
 
static func create(owner_id: int, laser_id: int) -> LaserDestroy:
	var info := LaserDestroy.new()
	info.packet_type = PACKET_TYPE.LASER_DESTROY
	info.flag = ENetPacketPeer.FLAG_RELIABLE
	info.owner_id = owner_id
	info.laser_id = laser_id
	return info
 
static func create_from_data(data: PackedByteArray) -> LaserDestroy:
	var info := LaserDestroy.new()
	info.decode(data)
	return info
 
func encode() -> PackedByteArray:
	var data := super.encode()
	data.resize(3)
	data.encode_u8(1, owner_id)
	data.encode_u8(2, laser_id)   # NEU
	return data
 
func decode(data: PackedByteArray) -> void:
	super.decode(data)
	owner_id = data.decode_u8(1)
	laser_id = data.decode_u8(2)
 
