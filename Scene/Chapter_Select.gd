extends Control

# Muat scene dialog di awal agar siap digunakan
var dialogue_scene = preload("res://Source/Scene/DialogueScene.tscn")
const MAIN_MENU_MUSIC_PATH = "res://Source/Sound/Legend Of Mana Opening Theme.mp3"

func _ready():
	$VBoxContainer/Chapter1.pressed.connect(on_chapter_1_pressed)
	$VBoxContainer/Chapter2.pressed.connect(on_chapter_2_pressed)
	$VBoxContainer/Chapter3.pressed.connect(on_chapter_3_pressed)
	$Back.pressed.connect(on_back_pressed)

func on_chapter_1_pressed():
	var dialogue_instance = dialogue_scene.instantiate()
	var chapter1_dialogue = get_chapter_1_dialogue()
	var background_path = "res://Source/Sprite/Background/Meadow.png"
	var dialogue_music_path = "res://Source/Sound/DialogTheme.mp3"
	var button_click_sfx = "res://Source/Sound/Pilih.mp3" 
	AudioManager.play_sfx(button_click_sfx)
	
	# --- Tambahkan jalur musik untuk map 1 ---
	var game_music_path = "res://Source/Sound/Plain.mp3"
	
	get_tree().get_root().add_child(dialogue_instance)
	await get_tree().process_frame
	
	# --- Panggilan yang diperbaiki dengan 5 argumen ---
	dialogue_instance.start_dialogue(chapter1_dialogue, "res://Source/Scene/dummymap.tscn", background_path, dialogue_music_path, game_music_path)
	
	self.hide()

func on_chapter_2_pressed():
	var dialogue_instance = dialogue_scene.instantiate()
	var chapter2_dialogue = get_chapter_2_dialogue()
	var dialogue_music_path = "res://Source/Sound/DialogTheme.mp3"
	var background_path = "res://Source/Sprite/Background/Dirt1.png"
	var button_click_sfx = "res://Source/Sound/Pilih.mp3" 
	AudioManager.play_sfx(button_click_sfx)
	
	# --- Tambahkan jalur musik untuk map 2 ---
	var game_music_path = "res://Source/Sound/Afterimage OST - 04 Rubiwood  #soundtrack.mp3"
	
	get_tree().get_root().add_child(dialogue_instance)
	await get_tree().process_frame
	
	# --- Panggilan yang diperbaiki dengan 5 argumen ---
	dialogue_instance.start_dialogue(chapter2_dialogue, "res://Source/Scene/SeizeMap.tscn", background_path, dialogue_music_path, game_music_path)
	
	self.hide()

func on_chapter_3_pressed():
	var dialogue_instance = dialogue_scene.instantiate()
	var chapter3_dialogue = get_chapter_3_dialogue()
	var dialogue_music_path = "res://Source/Sound/DialogTheme.mp3"
	var background_path = "res://Source/Sprite/Background/Castle2.png"
	var button_click_sfx = "res://Source/Sound/Pilih.mp3" 
	AudioManager.play_sfx(button_click_sfx)
	
	# --- Tambahkan jalur musik untuk map 3 ---
	var game_music_path = "res://Source/Sound/Castle.mp3"
	
	get_tree().get_root().add_child(dialogue_instance)
	await get_tree().process_frame
	
	# --- Panggilan yang diperbaiki dengan 5 argumen ---
	dialogue_instance.start_dialogue(chapter3_dialogue, "res://Source/Scene/Map3.tscn", background_path, dialogue_music_path, game_music_path)
	
	self.hide()

func on_back_pressed():
	# Kembali ke Main Menu
	get_tree().change_scene_to_file("res://Source/Scene/Main_Menu.tscn")

# Fungsi untuk menyediakan data dialog per chapter
func get_chapter_1_dialogue() -> Array:
	return [
		{ "speaker": "Seraphel", "text": "Lady Elieren, we have walked for three days, and the fire in our lantern is beginning to wane. Is this path we tread still leading to the light? I grow weary.", "side": "left" },
		{ "speaker": "Liora", "text": "Lord Seraphel, time is an illusion for mortals like us. Our journey is not about distance, but the endurance of the soul. Be patient, my brother.", "side": "left" },
		{ "speaker": "Elieren", "text": "Do not fret. We are truly close now. Perhaps. I can feel the beat of an ancient heart beneath this soil.", "side": "left" },
		{ "speaker": "Seraphel", "text": "Forgive me, my Lady. My doubts are a burden I must carry alone.", "side": "left" },
		{ "speaker": "Liora", "text": "Lady Elieren, Lord Seraphel. We are not alone. I can feel the whispers of shadows all around us.", "side": "left" },
		{ "speaker": "Demon", "text": "Ohohoho. Lost souls. Two mortals and one Elf in these lands? Perhaps they wish to be my subjects. My legion, attack them and spare the Elf. Drag her to me.", "side": "right" },
		{ "speaker": "Lich", "text": "The scent of fresh, young blood. This is no lunch, this is your last supper.", "side": "right" },
		{ "speaker": "Skeleton", "text": "That weapon... it will... be mine.", "side": "right" }
	]

func get_chapter_2_dialogue() -> Array:
	return [
		{ "speaker": "Elieren", "text": "Hmm, just as I suspected. The fires of this city have been extinguished, and a cold breath of malice lingers.", "side": "left" },
		{ "speaker": "Liora", "text": "Lady Elairen, there is no virtue in lingering. Let us cleanse this land of its foul inhabitants and make haste toward the castle. Perhaps what we seek lies within those desolate walls.", "side": "left" },
		{ "speaker": "Seraphel", "text": "Hey, are we simply plundering in the guise of heroes? I did not join this journey to become a vulture.", "side": "left" },
		{ "speaker": "Elieren", "text": "Do not be so quick to judge, Seraphel. Aid is rarely given without a price. If we liberate this city, perhaps its ruler will be kind enough to grant us our reward.", "side": "left" }
	]

func get_chapter_3_dialogue() -> Array:
	return [
		{ "speaker": "Demon", "text": "Behold! The fading echo of the Elf who, with her cohort of so-called heroes, sought to mend this broken world. It seems you have returned, Elairen, to witness its final decay.", "side": "right" },
		{ "speaker": "Elieren", "text": "If that is so, then you are nothing more than a fresh canvas for my worn blade. You will serve as my lesson.", "side": "left" },
		{ "speaker": "Seraphel", "text": "Do not be so hasty, old witch! Their numbers swell like a tide, a disciplined legion poised to strike. We are outnumbered.", "side": "left" },
		{ "speaker": "Liora", "text": "Lady Elairen, he speaks true. We must not delay. We should dispatch them quickly, before their ranks grow stronger.", "side": "left" },
		{ "speaker": "Elieren", "text": "A sound plan. But look... it seems they already possess the very thing we seek.", "side": "left" },
		{ "speaker": "Seraphel", "text": "Then there is no time for words! Hyaaaaaah!", "side": "left" },
		{ "speaker": "Liora", "text": "Lord Seraphel, wait!", "side": "left" },
		{ "speaker": "Skeleton", "text": "Prey...", "side": "right" },
		{ "speaker": "Lich", "text": "You will become... my plaything, foolish human.", "side": "right" }
		]
