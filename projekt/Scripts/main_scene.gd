extends Node2D

@onready var spawner: ObjectSpawner = $ObjectSpawner

func _ready():
	var map_seed: int
	seed(map_seed)
	for i in 20:  # Wie viele Asteroiden du willst
		spawner.spawn_random()
