extends "res://Source/Scene/unit.gd"

func init_unit():
	unit_name = "Seraphel"
	unit_type = "Fighter"
	is_player_controlled = true

	max_hp = 15
	hp = max_hp
	str = 8
	mag = 0
	skl = 3
	spd = 8
	lck = 5
	def = 8
	res = 8
	mov = 5
	atr = 2

	# Muat kedua senjata sebagai sumber daya (resource)
	var long_sword_weapon: Resource = preload("res://Source/Scene/LongSword.tres")
	var brigand_axe_weapon: Resource = preload("res://Source/Scene/BrigandAxe.tres")
	
	# Tambahkan kedua senjata ke dalam array weapon_list
	weapon_list = [long_sword_weapon, brigand_axe_weapon]
	
	# Tetapkan salah satu dari keduanya sebagai senjata yang dilengkapi di awal
	equipped_weapon = long_sword_weapon

	# Item default - tambahkan item dengan pelacakan penggunaan yang tepat
	var healing_item: Resource = preload("res://Source/Scene/sanguineflask.tres")
	add_item(healing_item)
