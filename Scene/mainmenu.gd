extends Control

const MAIN_MENU_MUSIC_PATH = "res://Source/Sound/Legend Of Mana Opening Theme.mp3"

func _ready():
	$BoxMenu/NewJourney.pressed.connect(on_start_pressed)
	$BoxMenu/Tutorial.pressed.connect(on_tutorial_pressed)
	$BoxMenu/Exit.pressed.connect(on_quit_pressed)
	$Credits.pressed.connect(on_credits_pressed)

func on_start_pressed():
	var button_click_sfx = "res://Source/Sound/Pilih.mp3"
	AudioManager.play_sfx(button_click_sfx)
	get_tree().change_scene_to_file("res://Source/Scene/Chapter_Select.tscn")

func on_tutorial_pressed():
	var button_click_sfx = "res://Source/Sound/Pilih.mp3"
	AudioManager.play_sfx(button_click_sfx)
	get_tree().change_scene_to_file("res://Source/Scene/tutoriallist.tscn")  # Scene tutorial

func on_quit_pressed():
	var button_click_sfx = "res://Source/Sound/Pilih.mp3"
	AudioManager.play_sfx(button_click_sfx)
	get_tree().quit()
	
func on_credits_pressed():
	var button_click_sfx = "res://Source/Sound/Pilih.mp3"
	AudioManager.play_sfx(button_click_sfx)
	get_tree().change_scene_to_file("res://Source/Scene/Credits.tscn")
