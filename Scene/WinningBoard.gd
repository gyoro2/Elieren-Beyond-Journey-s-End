# File: WinningBoard.gd
extends Control

@onready var title_label = $VBoxContainer/TitleLabel
@onready var message_label = $VBoxContainer/MessageLabel
@onready var restart_button = $VBoxContainer/HBoxContainer/RestartButton
@onready var quit_button = $VBoxContainer/HBoxContainer/QuitButton

func _ready():
	hide()
	# Hubungkan sinyal tombol (pastikan nodenya ada di scene Anda)
	restart_button.pressed.connect(_on_restart_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

func show_message(title: String, message: String):
	title_label.text = title
	message_label.text = message
	show()

func _on_restart_pressed():
	# Memuat ulang scene saat ini
	var button_click_sfx = "res://Source/Sound/Pilih.mp3" 
	AudioManager.play_sfx(button_click_sfx)
	get_tree().reload_current_scene()

func _on_quit_pressed():
	var button_click_sfx = "res://Source/Sound/Pilih.mp3"
	AudioManager.play_sfx(button_click_sfx)
	# Mengubah scene ke Main Menu
	get_tree().change_scene_to_file("res://Source/Scene/Chapter_Select.tscn")
