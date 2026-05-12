extends CanvasLayer
 
const WAITING_ROOM_SCENE = "res://Scene/WAITING_ROOM_SCENE.tscn"
 
@onready var winner_label: Label  = $PanelContainer/VBoxContainer/winner_label
@onready var back_button: Button  = $PanelContainer/VBoxContainer/back_button
 
func _ready() -> void:
	visible = false  # Erst bei Spielende anzeigen
 
	# Sowohl Server- als auch Client-Signal verbinden
	ServerNetworkGlobals.game_over.connect(_show_winner)
	ClientNetworkGlobales.game_over.connect(_show_winner)
 
 
func _show_winner(winner_name: String) -> void:
	if winner_name == "Niemand":
		winner_label.text = "Unentschieden!\nKein Sieger."
	else:
		winner_label.text = "🏆 %s gewinnt! 🏆" % winner_name
	visible = true
 
 
func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file(WAITING_ROOM_SCENE)
