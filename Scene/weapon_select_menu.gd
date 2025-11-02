extends CanvasLayer

signal weapon_selected(weapon)

@onready var weapon_button_scene := preload("res://Source/Scene/WeaponButton.tscn")
@onready var button_container := $MenuPanel/VBoxContainer
@onready var menu_panel := $MenuPanel

func show_weapons(weapon_list: Array, position: Vector2):
	# Bersihkan tombol lama
	for child in button_container.get_children():
		child.queue_free()

	# Tambahkan tombol baru
	for weapon in weapon_list:
		var button = weapon_button_scene.instantiate()
		button.text = weapon.name  # ✅ Gunakan weapon.name, bukan weapon.weapon_name
		button.pressed.connect(_on_weapon_button_pressed.bind(weapon))
		button_container.add_child(button)

	# Tampilkan menu
	menu_panel.global_position = position
	menu_panel.visible = true

func _on_weapon_button_pressed(weapon):
	emit_signal("weapon_selected", weapon) # Kirim instance weapon langsung
	menu_panel.visible = false
