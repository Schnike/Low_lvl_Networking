extends Node

const LOW_LEVEL_NETWORK_PLAYER = preload("res://Objects/Player/player.tscn")
## Mindestabstand zwischen Spawn-Punkten
const MIN_DISTANCE   := 200.0
## Radius der Overlap-Prüfung (sollte MIN_DISTANCE / 2 sein)
const CHECK_RADIUS   := 75.0
## Abstand zum Bildschirmrand
const SPAWN_MARGIN   := 300.0
## Maximale Versuche bevor Fallback genutzt wird
const MAX_ATTEMPTS   := 30

var player_colors: Array=[]
## Bereits belegte Spawn-Positionen in dieser Session
var _used_positions: Array[Vector2] = []
const PLAYER_COLORS := [
	Color.CYAN,
	Color.RED,
	Color.GREEN,
	Color.YELLOW,
	Color.BLUE_VIOLET,
	Color.ORANGE,
	Color.CADET_BLUE
]
func _ready() -> void:
	ServerNetworkGlobals.player_died.connect(_on_player_died)
	ClientNetworkGlobales.player_died.connect(_on_player_died)
	if LowLvlNetworkHandler.is_server:
		for peer_id in ServerNetworkGlobals.peer_ids:
			spawn_player(peer_id)
		LowLvlNetworkHandler.on_peer_connected.connect(spawn_player)
	else:
		if ClientNetworkGlobales.id != -1:
			spawn_player(ClientNetworkGlobales.id)
		for remote_id in ClientNetworkGlobales.remote_ids:
			if remote_id != ClientNetworkGlobales.id:
				spawn_player(remote_id)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func spawn_player(id: int) -> void:
	var player = LOW_LEVEL_NETWORK_PLAYER.instantiate()
	player.owner_id = id
	player.name = str(id)
	player.modulate = _color_for_id(id)
	add_child(player)
	var is_local: bool = (LowLvlNetworkHandler.is_server and id == 0) \
						 or (not LowLvlNetworkHandler.is_server and id == ClientNetworkGlobales.id)
	if is_local:
		var pos: Vector2 = await _find_spawn_position()
		player.global_position = pos
		_used_positions.append(pos)

## Sucht per Area2D-Overlap eine freie Spawn-Position.
## Gibt einen Fallback-Punkt zurück wenn nach MAX_ATTEMPTS kein freier Platz
## gefunden wurde.
func _find_spawn_position() -> Vector2:
	var screen: Vector2 = get_viewport().size
 
	# Temporäre Area2D zum Prüfen aufbauen
	var check_area := Area2D.new()
	var col        := CollisionShape2D.new()
	var circle     := CircleShape2D.new()
	circle.radius  = CHECK_RADIUS
	col.shape      = circle
	check_area.add_child(col)
	check_area.collision_mask = 3
	add_child(check_area)
 
	var result := Vector2.ZERO
	var found  := false
 
	for _attempt in MAX_ATTEMPTS:
		var candidate := Vector2(
			randf_range(SPAWN_MARGIN, screen.x - SPAWN_MARGIN),
			randf_range(SPAWN_MARGIN, screen.y - SPAWN_MARGIN)
		)
 
		# 1) Mindestabstand zu bereits gesetzten Spawn-Punkten prüfen
		if _too_close_to_used(candidate):
			continue
 
		# 2) Area2D an Kandidaten-Position setzen und einen Physics-Frame warten,
		#    damit Godot die Überlappungen berechnen kann
		check_area.global_position = candidate
		await get_tree().physics_frame
 
		# 3) Asteroiden / andere PhysicsBodies im Radius prüfen
		if check_area.has_overlapping_bodies():
			continue
 
		result = candidate
		found  = true
		break
 
	check_area.queue_free()
 
	if not found:
		push_warning("LowLvlPlayerSpawner: Kein freier Spawn-Punkt nach %d Versuchen – Fallback!" % MAX_ATTEMPTS)
		result = Vector2(
			randf_range(SPAWN_MARGIN, screen.x - SPAWN_MARGIN),
			randf_range(SPAWN_MARGIN, screen.y - SPAWN_MARGIN)
		)
 
	return result
 
 
func _too_close_to_used(candidate: Vector2) -> bool:
	for used in _used_positions:
		if candidate.distance_to(used) < MIN_DISTANCE:
			return true
	return false

func _color_for_id(id: int) -> Color:
	return PLAYER_COLORS[id % PLAYER_COLORS.size()]

func _on_player_died(peer_id: int) -> void:
	# Spieler-Node aus der Szene entfernen
	var player := get_node_or_null(str(peer_id))
	if player:
		player.queue_free()
