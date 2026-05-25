extends CanvasLayer
 
const WAITING_ROOM_SCENE = "res://Scene/WAITING_ROOM_SCENE.tscn"
 
@onready var winner_label: Label  = $PanelContainer/VBoxContainer/winner_label
@onready var back_button: Button  = $PanelContainer/VBoxContainer/back_button
@onready var win_container : VBoxContainer = $PanelContainer/VBoxContainer
@onready var leave_button: Button  = $PanelContainer/leave_button
const MENU_SCENE = "res://Scene/MENU_SCENE.tscn"
 
func _ready() -> void:
	win_container.visible = false  # Erst bei Spielende anzeigen
	leave_button.visible = false
	# Sowohl Server- als auch Client-Signal verbinden
	ServerNetworkGlobals.game_over.connect(_show_winner)
	ClientNetworkGlobales.game_over.connect(_show_winner)
 
 
func _unhandled_input(event):
	if event is InputEventKey:
		if Input.is_action_pressed("leave_ui"):
			leave_button.visible = !leave_button.visible

func _show_winner(winner_name: String) -> void:
	if winner_name == "Niemand":
		winner_label.text = "Unentschieden!\nKein Sieger."
	else:
		winner_label.text = "🏆 %s gewinnt! 🏆" % winner_name
	win_container.visible = true
	leave_button.visible = false
 
 
func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file(WAITING_ROOM_SCENE)


func _on_leave_game_pressed() -> void:
	if LowLvlNetworkHandler.is_server:
		LowLvlNetworkHandler.connection.destroy()
		LowLvlNetworkHandler.connection = null
		LowLvlNetworkHandler.is_server = false
		LowLvlNetworkHandler.client_peers.clear()
		ServerNetworkGlobals.lobby_players.clear()
		ServerNetworkGlobals.peer_ids.clear()
	else:
		LowLvlNetworkHandler.disconnected_to_client()
	get_tree().change_scene_to_file(MENU_SCENE)
