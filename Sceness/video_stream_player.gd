extends VideoStreamPlayer

func _ready() -> void:
	finished.connect(_on_finished) # tanpa string-string lagi
	play()

func _on_finished():
	go_to_main_menu()

func _input(event):
	if event.is_pressed():
		go_to_main_menu()

func go_to_main_menu():
	get_tree().change_scene_to_file("res://Main_Menu.tscn")
