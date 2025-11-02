extends "res://Source/Scene/unit.gd"

func init_unit():
	unit_name = "Obsidia"
	unit_type = "Demon"
	is_player_controlled = false

	max_hp = 15
	hp = max_hp
	str = 7
	mag = 0
	skl = 3
	spd = 3
	lck = 6
	def = 6
	res = 6
	mov = 5
	atr = 2

	# Muat kedua senjata sebagai resource
	var long_sword_weapon: Resource = preload("res://Source/Scene/LongSword.tres")
	var black_bow_weapon: Resource = preload("res://Source/Scene/BlackBow.tres")
	
	# Tambahkan kedua senjata ke dalam array weapon_list
	weapon_list = [long_sword_weapon, black_bow_weapon]
	
	# Tetapkan salah satu dari keduanya sebagai senjata yang dilengkapi di awal
	equipped_weapon = long_sword_weapon

# Item default - properly add item with usage tracking
	var healing_item: Resource = preload("res://Source/Scene/SanguineFlask+1.tres")
	add_item(healing_item)
