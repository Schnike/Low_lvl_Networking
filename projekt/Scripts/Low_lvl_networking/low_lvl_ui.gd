extends Node



func _on_server_pressed() -> void:
	LowLvlNetworkHandler.start_server()


func _on_client_pressed() -> void:
	LowLvlNetworkHandler.start_client()
