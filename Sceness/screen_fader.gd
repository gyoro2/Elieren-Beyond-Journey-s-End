extends CanvasLayer

signal fade_out_finished
signal fade_in_finished

@onready var anim = $FadeAnim

func _ready():
	pass

func fade_out():
	anim.play("fade_out")

func fade_in():
	anim.play("fade_in")

func _on_AnimationPlayer_animation_finished(anim_name: String):
	if anim_name == "fade_out":
		emit_signal("fade_out_finished")
	elif anim_name == "fade_in":
		emit_signal("fade_in_finished")
