extends CanvasLayer

@onready var label_name = $PanelContainer/VBoxContainer/LabelName
@onready var label_class = $PanelContainer/VBoxContainer/LabelClass
@onready var label_hp = $PanelContainer/VBoxContainer/LabelHP
@onready var label_str = $PanelContainer/VBoxContainer/LabelSTR
@onready var label_mag = $PanelContainer/VBoxContainer/LabelMAG
@onready var label_skl = $PanelContainer/VBoxContainer/LabelSKL
@onready var label_spd = $PanelContainer/VBoxContainer/LabelSPD
@onready var label_lck = $PanelContainer/VBoxContainer/LabelLCK
@onready var label_def = $PanelContainer/VBoxContainer/LabelDEF
@onready var label_res = $PanelContainer/VBoxContainer/LabelRES
@onready var label_mov = $PanelContainer/VBoxContainer/LabelMOV
@onready var label_avoid = $PanelContainer/VBoxContainer/LabelAvoid
@onready var label_weapon = $PanelContainer/VBoxContainer/LabelWeapon

func show_unit_info(unit: Unit):
	# Gunakan fungsi `get_detailed_status` untuk mendapatkan semua data sekaligus.
	var s = unit.get_detailed_status()

	label_name.text = "Name: " + str(s["name"])
	label_class.text = "Class: " + str(s["unit_type"])
	label_hp.text = "HP: " + str(s["hp"]) + "/" + str(s["max_hp"])
	label_str.text = "STR: " + str(s["str"])
	label_mag.text = "MAG: " + str(s["mag"])
	label_skl.text = "SKL: " + str(s["skl"])
	label_spd.text = "SPD: " + str(s["spd"])
	label_lck.text = "LCK: " + str(s["lck"])
	
	# --- PERBAIKAN UTAMA DI SINI ---
	# Hitung total bonus DEF dan RES, termasuk dari aksi Defend
	var total_def_bonus = s["terrain_def_bonus"] + (unit.defend_bonus if unit.is_defending else 0)
	var total_res_bonus = s["terrain_res_bonus"] + (unit.defend_bonus if unit.is_defending else 0)
	
	# Tampilkan nilai DEF dan RES total dengan bonus yang diperhitungkan
	label_def.text = "DEF: " + str(unit.def) + " (+" + str(total_def_bonus) + ")"
	label_res.text = "RES: " + str(unit.res) + " (+" + str(total_res_bonus) + ")"
	# ---
	
	label_mov.text = "MOV: " + str(s["mov"])
	
	# Menampilkan total hindaran dan bonus dari terrain
	label_avoid.text = "AVO: " + str(s["total_avoid"]) + " (+" + str(s["terrain_avoid_bonus"]) + ")"
	
	# Menampilkan nama senjata yang dilengkapi
	label_weapon.text = "Weapon: " + str(s["equipped_weapon"])
	
	visible = true

func hide_panel():
	visible = false
