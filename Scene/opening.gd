extends Control

@onready var blur_overlay = $BlurOverlay
@onready var fade_overlay = $FadeOverlay
@onready var timer = $Timer

func _ready():
	# Atur nilai awal
	AudioManager.play_music("res://Source/Sound/Legend Of Mana Opening Theme.mp3")
	blur_overlay.material.set_shader_parameter("strength", 0.0)
	fade_overlay.modulate.a = 1.0  # Mulai dari hitam penuh

	# Mulai fade-in dari hitam ke terang selama 2 detik
	var tween = create_tween()
	tween.tween_property(fade_overlay, "modulate:a", 0.0, 2.0)

	# Setelah 2 detik fade-in, mulai timer untuk transisi keluar
	timer.start(4.0)  # Tunggu 4 detik sebelum transisi blur (jadi total 6 detik dari awal)

func _on_Timer_timeout():
	var tween = create_tween()

	# Blur muncul selama 4 detik
	tween.tween_property(
		blur_overlay.material,
		"shader_parameter/strength",
		1.0, 4.0
	)

	# Fade to black juga 4 detik, paralel
	tween.tween_property(
		fade_overlay,
		"modulate:a",
		1.0, 4.0
	)

	# Setelah selesai, masuk ke main menu
	tween.tween_callback(Callable(self, "_go_to_main_menu"))

func _go_to_main_menu():
	get_tree().change_scene_to_file("res://Source/Scene/Main_Menu.tscn")
