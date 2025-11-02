extends Control

@onready var name_label = $ChatBox/CharacterName
@onready var dialogue_text = $ChatBox/DialogueText
@onready var next_button = $ChatBox/NextButton
@onready var character_image = $CharacterImage

var conversations = [
	{
		"name": "Elieren",
		"text": "Unthinkable... After five long winters, thou hast mustered five magicks for the mundane, and two to smite thine foes.",
		"image": "res://Source/Sprite/Unit/Frieren1.png"
	},
	{
		"name": "Elieren",
		"text": "Mayhap… an Undead yet lingers in yonder gloom.",
		"image": "res://Source/Sprite/Unit/Frieren1.png"
	},
	{
		"name": "Elieren",
		"text": "T'was but jape, naught but wind and whimsy. Bleh.",
		"image": "res://Source/Sprite/Unit/Frieren1.png"
	},
	{
		"name": "Undead",
		"text": "Behold... Elieren, the bane of our dread king. Should we strike her down, a mighty boon shall be ours.",
		"image": "res://Source/Sprite/Unit/skeleton.png"
	},
	{
		"name": "Elieren",
		"text": "Hah… mayhap the gods did heed my tongue. Best I still it, lest doom fall swifter next time.",
		"image": "res://Source/Sprite/Unit/Frieren1.png"
	}
]

var current_index = 0

func _ready():
	_show_dialogue(current_index)
	next_button.pressed.connect(_on_next_pressed)

func _on_next_pressed():
	current_index += 1
	if current_index < conversations.size():
		_show_dialogue(current_index)
	else:
		get_tree().change_scene_to_file("res://Scenes/BattleScene.tscn")


func _show_dialogue(index: int):
	var entry = conversations[index]
	name_label.text = entry["name"]
	dialogue_text.text = entry["text"]
	character_image.texture = load(entry["image"])
