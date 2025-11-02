extends "res://Source/Scene/unit.gd"

func init_unit():
	unit_name = "Kaori"
	unit_type = "Skeleton"
	is_player_controlled = false

	max_hp = 12
	hp = max_hp
	str = 7
	mag = 0
	skl = 5
	spd = 4
	lck = 4
	def = 2
	res = 3
	mov = 4
	atr = 1

	# Senjata default
	var default_weapon: Resource = preload("res://Source/Scene/Partizan.tres")
	weapon_list = [default_weapon]
	equipped_weapon = default_weapon

# Item default - properly add item with usage tracking
	var healing_item: Resource = preload("res://Source/Scene/SanguineFlask+1.tres")
	add_item(healing_item)
