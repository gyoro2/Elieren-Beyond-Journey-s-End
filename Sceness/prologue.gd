extends Control

@onready var label = $NarrationText
@onready var music = $MusicPlayer
@onready var skip_button = $HBoxContainer/SkipButton
#@onready var screen_fader = $ScreenFader  # Pastikan ScreenFader ini adalah node instan dari ScreenFader.tscn

var texts = [
	"In lands unseen, the stars bore witness to a sorceress among the brave. Elieren — a name carried on trembling winds.",
	"They who stood against the Abyss… laid low the Demon King, and lived to bear the burden.",
	"With the demon undone, the fellowship crumbled. And thus, we find ourselves… in the aftermath.",
	"With the crown of battle behind her, Elieren seeks a road yet unwalked, her own tale to carve in the dark."
]

var current_index := 0
var skip_requested := false
var typing := false

func _ready():
	label.bbcode_enabled = true
	label.text = ""
	music.play()
	#screen_fader.fade_in()
	await _next_text()

func _next_text() -> void:
	if current_index >= texts.size() or skip_requested:
		#screen_fader.fade_out()
		#screen_fader.connect("fade_out_finished", Callable(self, "_goto_next_scene"))
		return

	label.text = ""
	typing = true
	await _voice_and_typewrite(texts[current_index])
	typing = false
	current_index += 1

func _voice_and_typewrite(text: String) -> void:
	var chars = text.split("")
	for c in chars:
		label.append_text(c)
		await get_tree().create_timer(0.05).timeout
		if skip_requested:
			return

func _on_skip_button_pressed() -> void:
	skip_requested = true
	get_tree().change_scene_to_file("res://GameScene.tscn")
	#screen_fader.fade_out()
	#screen_fader.connect("fade_out_finished", Callable(self, "_goto_next_scene"))

#func _goto_next_scene():
	#get_tree().change_scene_to_file("res://GameScene.tscn")

func _input(event):
	if event.is_action_pressed("ui_accept") and not typing:
		_next_text()
