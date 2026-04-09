extends Container
class_name MainMenuUI

func _on_join_pressed() -> void:
	hide_menu()
	LowLvlNetworkHandler.start_client()


func _on_host_pressed() -> void:
	hide_menu()
	LowLvlNetworkHandler.start_server()

func show_menu():
	show()

func hide_menu():
	hide()
