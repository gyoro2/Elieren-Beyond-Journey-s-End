# File: TurnTransitionPanel.gd
extends Control

@onready var message_label = $VBoxContainer/MessageLabel
var tween: Tween

func show_turn_message(message: String, color: Color):
	message_label.text = message
	message_label.add_theme_color_override("font_color", color)
	
	# Atur opacity (alpha) ke 0 untuk efek fade-in
	modulate.a = 0
	visible = true
	
	# Animasi fade-in
	if tween:
		tween.kill()
	
	tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.5)
	
	# Tunggu sebentar lalu fade-out
	tween.tween_interval(1.5)
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	
	await tween.finished
	visible = false
