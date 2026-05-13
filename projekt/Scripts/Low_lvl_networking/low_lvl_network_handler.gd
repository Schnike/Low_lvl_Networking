extends Node

# Server signals
signal on_peer_connected(peer_id: int)
signal one_peer_disconnected(peer_id: int)
signal one_server_packet(peer_id: int, data: PackedByteArray)

# Client signals
signal one_connected_to_server()
signal one_disconnected_from_server()
signal on_client_packet(data: PackedByteArray)

# Server variables
var available_peer_ids: Array = range(255, 0, -1)
var client_peers: Dictionary[int, ENetPacketPeer]

# Client variables
var server_peer: ENetPacketPeer

# General variables 
var connection: ENetConnection
var is_server: bool = false

var local_ip: String
var _http: HTTPRequest

func _ready() -> void:
	_http = HTTPRequest.new()
	add_child(_http)
	_http.request_completed.connect(_on_ip_fetched)
	_http.request("https://api.ipify.org")

func _on_ip_fetched(result, response_code, headers, body: PackedByteArray) -> void:
	if response_code == 200:
		local_ip = body.get_string_from_utf8()
		print("Öffentliche IP: ", local_ip)

func _process(delta: float) -> void:
	if connection == null: return
	handle_events()
	
func handle_events() -> void:
	var packet_event: Array = connection.service()
	var event_type: ENetConnection.EventType = packet_event[0]
	
	while event_type != ENetConnection.EVENT_NONE:
		var peer: ENetPacketPeer = packet_event[1]
		match event_type:
			ENetConnection.EVENT_ERROR:
				push_warning("Package resulted in an unknown error!")
				return
			
			ENetConnection.EVENT_CONNECT:
				if is_server:
					peer_connected(peer)
				else:
					connected_to_server()
			
			ENetConnection.EVENT_DISCONNECT:
				if is_server:
					peer_disconnected(peer)
				else:
					disconnected_to_server()
					return # Return because connection was set to null
			
			ENetConnection.EVENT_RECEIVE:
				if is_server:
					one_server_packet.emit(peer.get_meta("id"), peer.get_packet())
				else:
					on_client_packet.emit(peer.get_packet())
			
		# Call service() again to handle remaining packets in current while loop
		packet_event = connection.service()
		event_type = packet_event[0]
		
	

func start_server(ip_address: String = "0.0.0.0", port: int = 42069) -> void:
	connection = ENetConnection.new()
	var error: Error = connection.create_host_bound(ip_address, port)
	if error:
		print("Server starting failed: ", error_string(error))
		connection = null
		return
	print("Server started IP: ", ip_address)
	is_server = true

func peer_connected(peer: ENetPacketPeer) -> void:
	var peer_id: int = available_peer_ids.pop_back()
	peer.set_meta("id", peer_id)
	client_peers[peer_id] = peer
	
	print("Peer connected with assigned id: ", peer_id)
	on_peer_connected.emit(peer_id)

func peer_disconnected(peer: ENetPacketPeer) -> void:
	var peer_id: int = peer.get_meta("id")
	available_peer_ids.push_back(peer_id)
	
	print("Successfully disconnected: ", peer_id, " from server")
	one_peer_disconnected.emit(peer_id)

func start_client(ip_address: String = "127.0.0.1", port: int = 42069) -> void:
	connection = ENetConnection.new()
	var error: Error = connection.create_host(1)
	if error:
		print("Client starting failed: ", error_string(error))
		connection = null
		return
	print("client started IP: ", ip_address)
	server_peer = connection.connect_to_host(ip_address, port)

func disconnected_to_client() -> void:
	if is_server: return
	
	server_peer.peer_disconnect()

func connected_to_server() -> void:
	print("Succesfully connetcted to server!")
	one_connected_to_server.emit()
	
func disconnected_to_server() -> void:
	print("Succesfully disconnetcted from server!")
	one_disconnected_from_server.emit()
	connection = null
