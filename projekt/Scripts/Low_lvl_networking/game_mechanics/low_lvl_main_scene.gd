extends Node2D

@onready var spawner: ObjectSpawner = $ObjectSpawner
@onready var player_spawner = $PlayerSpawner
func _ready():
	var map_seed: int
	if LowLvlNetworkHandler.is_server:
		map_seed = ServerNetworkGlobals.map_seed
	else:
		map_seed = ClientNetworkGlobales.map_seed
	seed(map_seed)
	for i in 20:
		spawner.spawn_random()
	
	await get_tree().physics_frame
	player_spawner.spawn_all_players()
