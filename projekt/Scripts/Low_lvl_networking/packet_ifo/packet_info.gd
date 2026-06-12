class_name PacketInfo

enum PACKET_TYPE {
	ID_ASSIGNMENT   = 0,  # Server → neuer Client: weist Peer-ID und Remote-IDs zu
	LOBBY_INFO      = 1,  # Client → Server: eigener Name nach Connect
	LOBBY_STATE     = 2,  # Server → Client: alle aktuellen Spieler
	PLAYER_LEFT     = 3,  # Server → alle:  wer hat die Lobby verlassen
	GAME_START      = 4,  # Server → alle:  Spiel startet (inkl. Map-Seed)
	GAME_OVER       = 5,  # Server → alle:  Spiel beendet (Sieger-ID)
	LASER_DESTROY   = 6,  # Beide  → Server/alle: Laser wurde zerstört
	LASER_SPAWN     = 7,  # Beide  → Server/alle: Laser wurde abgefeuert
	PLAYER_POSITION = 8,  # Beide  → Server/alle: Position & Rotation eines Spielers
	PLAYER_DEATH    = 9,  # Beide  → Server: Spieler gestorben
	PLAYERS_STATE   = 10, # Server → neuer Client: alle aktuellen Spieler im Spiel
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
