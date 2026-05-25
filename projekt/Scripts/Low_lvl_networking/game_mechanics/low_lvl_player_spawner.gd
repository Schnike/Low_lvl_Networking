extends Node

const LOW_LEVEL_NETWORK_PLAYER = preload("res://Objects/Player/player.tscn")
const MIN_DISTANCE   := 200.0
const CHECK_RADIUS   := 75.0
const SPAWN_MARGIN   := 300.0
const MAX_ATTEMPTS   := 30
var player_colors: Array=[]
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


func spawn_all_players() -> void:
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

func spawn_player(id: int) -> void:
	var player = LOW_LEVEL_NETWORK_PLAYER.instantiate()
	player.owner_id = id
	player.name = str(id)
	player.modulate = _color_for_id(id)

	var is_local: bool = (LowLvlNetworkHandler.is_server and id == 0) \
						 or (not LowLvlNetworkHandler.is_server and id == ClientNetworkGlobales.id)
	if is_local:
		var pos: Vector2 = _find_spawn_position()  # kein await mehr
		add_child(player)
		player.global_position = pos
		_used_positions.append(pos)
	else:
		add_child(player)

# Komplett ersetzen:
func _find_spawn_position() -> Vector2:
	var screen: Vector2 = get_viewport().size
	var margin := SPAWN_MARGIN

	var shape := CircleShape2D.new()
	shape.radius = CHECK_RADIUS
	var space_state := get_viewport().get_world_2d().direct_space_state

	for _attempt in MAX_ATTEMPTS:
		var candidate := Vector2(
			randf_range(margin, screen.x - margin),
			randf_range(margin, screen.y - margin)
		)

		if _too_close_to_used(candidate):
			continue

		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = shape
		query.transform = Transform2D(0, candidate)
		query.collide_with_bodies = true
		query.collide_with_areas = true

		if space_state.intersect_shape(query).is_empty():
			return candidate

	push_warning("LowLvlPlayerSpawner: Kein freier Platz – Fallback!")
	return Vector2(
		randf_range(margin, screen.x - margin),
		randf_range(margin, screen.y - margin)
	)
 
 
func _too_close_to_used(candidate: Vector2) -> bool:
	for used in _used_positions:
		if candidate.distance_to(used) < MIN_DISTANCE:
			return true
	return false

func _color_for_id(id: int) -> Color:
	return PLAYER_COLORS[id % PLAYER_COLORS.size()]

func _on_player_died(peer_id: int) -> void:
	var player := get_node_or_null(str(peer_id))
	if player:
		player.queue_free()
