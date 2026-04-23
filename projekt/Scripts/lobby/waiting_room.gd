extends Control

## Node-Struktur (im Editor erstellen):
## Control  ← dieses Script
## └── VBoxContainer
##     ├── Label           Text: "Warteraum"
##     ├── Label           → player_count_label
##     ├── VBoxContainer   → player_list
##     ├── HSeparator
##     ├── Button          → start_button  Text: "Spiel starten"
##     └── Button          → leave_button  Text: "Verlassen"

@onready var player_list        : VBoxContainer = $VBoxContainer/player_list
@onready var player_count_label : Label         = $VBoxContainer/player_count_label
@onready var start_button       : Button        = $VBoxContainer/start_button
@onready var leave_button       : Button        = $VBoxContainer/leave_button

const MENU_SCENE = "res://Scene/MENU_SCENE.tscn" # ← anpassen
const GAME_SCENE = "res://Scene/GAME_SCENE.tscn" # ← anpassen

func _ready() -> void:
	start_button.visible  = LowLvlNetworkHandler.is_server

	
	if LowLvlNetworkHandler.is_server:
		ServerNetworkGlobals.player_joined_lobby.connect(_on_player_joined)
		ServerNetworkGlobals.player_left_lobby.connect(_on_player_left)
		ServerNetworkGlobals.game_started.connect(_on_game_start)
		_rebuild_from.call_deferred(ServerNetworkGlobals.lobby_players)
	else:
		ClientNetworkGlobales.player_joined_lobby.connect(_on_player_joined)
		ClientNetworkGlobales.player_left_lobby.connect(_on_player_left)
		ClientNetworkGlobales.lobby_state_received.connect(_rebuild_from)
		ClientNetworkGlobales.game_start_received.connect(_on_game_start)
		LowLvlNetworkHandler.one_disconnected_from_server.connect(_on_disconnected)
		_rebuild_from.call_deferred(ClientNetworkGlobales.lobby_players)

# ── Lobby Events ───────────────────────────────────────────────────────────

func _on_player_joined(peer_id: int, player_name: String) -> void:
	_add_entry(peer_id, player_name)
	print("player "+player_name+" joined")
	_update_count()

func _on_player_left(peer_id: int) -> void:
	for child in player_list.get_children():
		if child.get_meta("peer_id", -1) == peer_id:
			child.queue_free()
	_update_count()

func _on_game_start(map_seed: int) -> void:
	if LowLvlNetworkHandler.is_server:
		ServerNetworkGlobals.map_seed = map_seed
	else:
		ClientNetworkGlobales.map_seed = map_seed
	get_tree().change_scene_to_file(GAME_SCENE)

func _on_disconnected() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)

# ── Spielerliste ───────────────────────────────────────────────────────────

func _rebuild_from(players: Dictionary) -> void:
	for child in player_list.get_children():
		child.free()
	for pid in players:
		_add_entry(pid, players[pid])
	_update_count()

func _add_entry(peer_id: int, player_name: String) -> void:
	for child in player_list.get_children():
		if child.get_meta("peer_id", -1) == peer_id:
			return  # Schon vorhanden
	var label := Label.new()
	var is_host := (peer_id == 0)
	label.text = "%s%s" % [player_name, "  👑" if is_host else ""]
	label.set_meta("peer_id", peer_id)
	player_list.add_child(label)

func _update_count() -> void:
	var count: int
	if LowLvlNetworkHandler.is_server:
		count = ServerNetworkGlobals.lobby_players.size()
	else:
		count = ClientNetworkGlobales.lobby_players.size()
	print("Player Count: ", count)
	player_count_label.text = "Spieler: %d" % count

# ── Button Events ──────────────────────────────────────────────────────────

func _on_start_button_pressed() -> void:
	ServerNetworkGlobals.start_game()


func _on_leave_button_pressed() -> void:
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
