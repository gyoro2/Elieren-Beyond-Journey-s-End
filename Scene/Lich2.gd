extends "res://Source/Scene/unit.gd"

func init_unit():
	unit_name = "Faramis"
	unit_type = "Lich"
	is_player_controlled = false

	max_hp = 11
	hp = max_hp
	str = 0
	mag = 9
	skl = 6
	spd = 4
	lck = 5
	def = 2
	res = 7
	mov = 4
	atr = 2

	# Senjata default
	var default_weapon: Resource = preload("res://Source/Scene/SoulsDregs.tres")
	weapon_list = [default_weapon]
	equipped_weapon = default_weapon

# Item default - properly add item with usage tracking
	var healing_item: Resource = preload("res://Source/Scene/SanguineFlask+1.tres")
	add_item(healing_item)
