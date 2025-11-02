# File: Credits.gd
extends Control

func _on_back_pressed():
	var button_click_sfx = "res://Source/Sound/Pilih.mp3"
	AudioManager.play_sfx(button_click_sfx)
	get_tree().change_scene_to_file("res://Source/Scene/Main_Menu.tscn")
