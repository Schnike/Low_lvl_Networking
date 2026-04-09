extends Node

signal handle_player_position(peer_id: int, player_position: PlayerPosition)

var peer_ids: Array[int]

func _ready() -> void:
	LowLvlNetworkHandler.on_peer_connected.connect(on_peer_connected)
	LowLvlNetworkHandler.one_peer_disconnected.connect(one_peer_disconnected)
	LowLvlNetworkHandler.one_server_packet.connect(one_server_packet)

func on_peer_connected(peer_id: int) -> void:
	peer_ids.append(peer_id)
	
	IDAssignement.create(peer_id, peer_ids).broadcast(LowLvlNetworkHandler.connection)
	
func one_peer_disconnected(peer_id: int) -> void:
	peer_ids.erase(peer_id)
	
# Ceate IDUnassignment to broadcast to all still connected peers

func one_server_packet(peer_id: int, data: PackedByteArray) -> void:
	var packet_type: int = data.decode_u8(0)
	match packet_type:
		PacketInfo.PACKET_TYPE.PLAYER_POSITION:
			handle_player_position.emit(peer_id, PlayerPosition.create_from_data((data)))
		
		_:
			push_error("Packet type with index ", data[0]," unhandled!")
