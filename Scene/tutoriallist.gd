extends Control

@onready var slides = $Slide.get_children()
@onready var left_button = $Left
@onready var right_button = $Right
@onready var back_button = $Back
@onready var dots = $Dot.get_children()

var current_slide := 0

func _ready() -> void:
	AudioManager.play_music("res://Source/Sound/Legend Of Mana Opening Theme.mp3")
	left_button.pressed.connect(_on_left_button_pressed)
	right_button.pressed.connect(_on_right_button_pressed)
	back_button.pressed.connect(_on_back_button_pressed)

	# Hide semua slide kecuali yang aktif
	for slide in slides:
		slide.visible = false

	slides[current_slide].visible = true

	update_dots()

func _on_left_button_pressed() -> void:
	var button_click_sfx = "res://Source/Sound/Pilih.mp3" 
	AudioManager.play_sfx(button_click_sfx)
	if current_slide > 0:
		current_slide -= 1
		update_slide()

func _on_right_button_pressed() -> void:
	var button_click_sfx = "res://Source/Sound/Pilih.mp3" 
	AudioManager.play_sfx(button_click_sfx)
	if current_slide < slides.size() - 1:
		current_slide += 1
		update_slide()

func _on_back_button_pressed() -> void:
	var button_click_sfx = "res://Source/Sound/Pilih.mp3" 
	AudioManager.play_sfx(button_click_sfx)
	get_tree().change_scene_to_file("res://Source/Scene/Main_Menu.tscn")

func update_slide() -> void:
	for i in range(slides.size()):
		slides[i].visible = (i == current_slide)
	
	update_dots()

func update_dots() -> void:
	for i in range(dots.size()):
		if i == current_slide:
			dots[i].modulate = Color(0.2, 0.6, 1) # biru terang
		else:
			dots[i].modulate = Color(0.7, 0.7, 0.7) # abu-abu muda
