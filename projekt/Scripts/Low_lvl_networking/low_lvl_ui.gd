extends Control
class_name MainMenuUI
 
## Node-Struktur (im Editor erstellen):
## Container  ← dieses Script
## └── VBoxContainer
##     ├── LineEdit  → name_input    (Placeholder: "Dein Name")
##     ├── LineEdit  → ip_input      (Placeholder: "127.0.0.1")
##     ├── Button    → join_button   Text: "Beitreten"
##     ├── Button    → host_button   Text: "Server hosten"
##     └── Label     → status_label
 
@onready var name_input   : LineEdit = $VBoxContainer/name_input
@onready var ip_input     : LineEdit = $VBoxContainer/ip_input
@onready var status_label : Label    = $VBoxContainer/status_label
 
const WAITING_ROOM_SCENE = "res://Scene/WAITING_ROOM_SCENE.tscn"
 
func _ready() -> void:
	ip_input.text  = "127.0.0.1"
	status_label.text = ""
	LowLvlNetworkHandler.one_connected_to_server.connect(_on_connected)
  
 
func _on_connected() -> void:
	get_tree().change_scene_to_file(WAITING_ROOM_SCENE)
 
func _set_status(text: String, is_error: bool = false) -> void:
	status_label.text = text
	status_label.modulate = Color.RED if is_error else Color.WHITE


func _on_join_button_pressed() -> void:
	var player_name := name_input.text.strip_edges()
	if player_name.is_empty():
		_set_status("Bitte einen Namen eingeben!", true)
		return
	
	ClientNetworkGlobales.local_player_name = player_name
	var ip := ip_input.text.strip_edges()
	if ip.is_empty():
		ip = "127.0.0.1"
	
	_set_status("Verbinde mit %s ..." % ip)
	LowLvlNetworkHandler.start_client(ip)


func _on_host_button_pressed() -> void:
	var player_name := name_input.text.strip_edges()
	if player_name.is_empty():
		_set_status("Bitte einen Namen eingeben!", true)
		return
	
	_set_status("Starte Server ...")
	LowLvlNetworkHandler.start_server()
	
	# Host direkt in Lobby eintragen und Warteraum laden
	ServerNetworkGlobals.lobby_players[0] = player_name
	ServerNetworkGlobals.player_joined_lobby.emit(0, player_name)
	get_tree().change_scene_to_file(WAITING_ROOM_SCENE)
