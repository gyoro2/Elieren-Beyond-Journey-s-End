extends Control

# Referensi ke node-node UI Anda
@onready var dialog_box = $Dialog
@onready var speaker_name_label = $NameLabel
@onready var dialog_text_label = $TextLabel
@onready var left_portrait = $PortraitKiri
@onready var right_portrait = $PortraitKanan
@onready var background = $Background

# Array dialog dan indeks saat ini
var dialog_data = []
var current_dialog_index = 0
var target_game_scene: String
var game_music_path: String

func _ready():
	# Sembunyikan UI saat pertama kali dimuat
	hide()
	left_portrait.hide()
	right_portrait.hide()

func _input(event):
	# Lanjutkan dialog saat pemain menekan spasi
	if event.is_action_pressed("ui_accept"):
		advance_dialogue()

func start_dialogue(new_dialog_data: Array, next_scene_path: String, background_path: String, dialogue_music_path: String, game_music_path_arg: String):
	# Panggil AudioManager global untuk memainkan musik dialog
	AudioManager.play_music(dialogue_music_path)
	
	game_music_path = game_music_path_arg
	
	dialog_data = new_dialog_data
	target_game_scene = next_scene_path
	background.texture = load(background_path)

	show()
	advance_dialogue()

func advance_dialogue():
	if current_dialog_index < dialog_data.size():
		var current_line = dialog_data[current_dialog_index]
		
		speaker_name_label.text = current_line.speaker
		dialog_text_label.text = current_line.text

		update_portraits(current_line.speaker, current_line.side)

		current_dialog_index += 1
	else:
		# Dialog selesai, putar musik game sebelum pindah scene
		print("✅ Dialog selesai. Memutar musik game: ", game_music_path)
		AudioManager.play_music(game_music_path, -10.0, true) # `true` untuk restart paksa
		get_tree().change_scene_to_file(target_game_scene)

func update_portraits(speaker_name: String, side: String):
	var portrait_path = get_portrait_path(speaker_name)

	if side == "left":
		left_portrait.texture = load(portrait_path)
		left_portrait.show()
		right_portrait.hide()
	elif side == "right":
		right_portrait.texture = load(portrait_path)
		right_portrait.show()
		left_portrait.hide()

func get_portrait_path(name: String) -> String:
	match name:
		"Elieren": return "res://Source/Sprite/Unit Pemain/Elieren/Frieren1.png"
		"Seraphel": return "res://Source/Sprite/Unit Pemain/Astael/AstaFace.png"
		"Liora": return "res://Source/Sprite/Unit Pemain/Fern/Fernn.png"
		"Skeleton": return "res://Source/Sprite/Enemy/Skeleton.png"
		"Lich": return "res://Source/Sprite/Enemy/Lich.png"
		"Demon": return "res://Source/Sprite/Enemy/Demon.png"
		_: return "res://path/ke/placeholder.png" # Ini adalah potret default jika nama tidak ditemukan
