extends "res://Source/Scene/unit.gd"

func init_unit():
	unit_name = "Liora"
	unit_type = "Mage"
	is_player_controlled = true

	max_hp = 11
	hp = max_hp
	str = 0
	mag = 9
	skl = 6
	spd = 6
	lck = 6
	def = 2
	res = 9
	mov = 4
	atr = 2

	# Senjata default
	var default_weapon: Resource = preload("res://Source/Scene/WispLance.tres")
	weapon_list = [default_weapon]
	equipped_weapon = default_weapon

	# Item default - properly add item with usage tracking
	var healing_item: Resource = preload("res://Source/Scene/sanguineflask.tres")
	add_item(healing_item)
