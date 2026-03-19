extends TileMapLayer

var fnl := FastNoiseLite.new()
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	randomize()
	fnl.seed = randi()
	fnl.noise_type = FastNoiseLite.TYPE_PERLIN
	fnl.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	fnl.fractal_octaves = 4
	generateMap()


func generateMap() -> void:
	for x in range(640):
		for y in range(360):
			var noiseVal := fnl.get_noise_2d(x,y)
			if noiseVal < 0.15:
				set_cell(Vector2i(x, y), 0, Vector2i(1, 1))



func _input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		get_tree().reload_current_scene()
