extends Control

@onready var ClickSFX = $ClickSFX
@onready var AlgorithmOption = $AlgorithmSelect/AlgorithmOption
var screen_fader: Node
var selected_algorithm := "Minimax Approximation"

func _ready() -> void:
	if not MainMenuMusic.playing and not MainMenuMusic.already_played:
		MainMenuMusic.play()
		MainMenuMusic.already_played = true

	AlgorithmOption.clear()
	AlgorithmOption.add_item("Minimax Approximation")
	AlgorithmOption.add_item("A*")  # Ganti nama yang lebih jelas
	AlgorithmOption.select(0)
	selected_algorithm = AlgorithmOption.get_item_text(0)
	AlgorithmOption.connect("item_selected", Callable(self, "_on_algorithm_selected"))

func _on_algorithm_selected(index: int) -> void:
	selected_algorithm = AlgorithmOption.get_item_text(index)

func _on_new_journey_pressed() -> void:
	ClickSFX.play()
	if MainMenuMusic:
		MainMenuMusic.stop()
	
	GameConfig.selected_algorithm = selected_algorithm
	get_tree().change_scene_to_file("res://Prologue.tscn")

func _on_fade_complete() -> void:
	pass

func _on_exit_pressed() -> void:
	ClickSFX.play()
	get_tree().quit()

func _on_tutorial_pressed() -> void:
	ClickSFX.play()
	get_tree().change_scene_to_file("res://tutorial_list1.tscn")
