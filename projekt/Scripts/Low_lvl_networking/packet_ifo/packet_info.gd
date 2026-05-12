#Baseclass
class_name PacketInfo

enum PACKET_TYPE{
	ID_ASSIGNMENT = 0,
	LOBBY_INFO      = 1,  # Client → Server: eigener Name nach Connect
	LOBBY_STATE     = 2,  # Server → Client: alle aktuellen Spieler
	PLAYER_LEFT     = 3,  # Server → alle:  wer hat die Lobby verlassen
	GAME_START      = 4,  # Server → alle:  Spiel startet
	GAME_OVER      = 5,
	LASER_DESTROY = 6,
	LASER_SPAWN = 7,
	LASER_POSITION = 8,
	PLAYER_POSITION = 9, 
	PLAYER_DEATH = 10,
	PLAYERS_STATE = 11,
}

var packet_type: PACKET_TYPE
var flag: int


func encode() -> PackedByteArray:
	var data: PackedByteArray
	data.resize(1)
	data.encode_u8(0, packet_type)
	return data
	
func decode(data: PackedByteArray) -> void:
	packet_type = data.decode_u8(0)
	
func send(target: ENetPacketPeer) -> void:
	target.send(0, encode(), flag)
	
func broadcast(server: ENetConnection) -> void:
	server.broadcast(0, encode(), flag)
