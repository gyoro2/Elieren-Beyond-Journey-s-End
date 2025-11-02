# File: TerrainInfoPanel.gd
extends Control
class_name TerrainInfoPanel

@onready var terrain_name_label = $VBoxContainer/TerrainNameLabel
@onready var effects_label = $VBoxContainer/effects_label
@onready var description_label = $VBoxContainer/description_label
@onready var background_panel = $BackgroundPanel

var is_showing = false
var panel_padding = Vector2(10, 10) # Tambahan ruang di sekitar teks

func _ready():
	hide()
	if background_panel:
		background_panel.color = Color(0, 0, 0, 0.8)

func show_terrain_info(terrain_info: Dictionary, screen_position: Vector2):
	if not terrain_info or terrain_info.is_empty():
		hide_terrain_info()
		return

	# Nama terrain
	if terrain_name_label:
		terrain_name_label.text = terrain_info.get("name", "Unknown")
		terrain_name_label.add_theme_color_override("font_color", Color.YELLOW)

	# Efek terrain dasar
	var effects_text = ""
	var def_bonus = terrain_info.get("def_bonus", 0)
	var res_bonus = terrain_info.get("res_bonus", 0)
	var avoid_bonus = terrain_info.get("avoid_bonus", 0)
	var healing = terrain_info.get("healing", 0)
	var movement_cost = terrain_info.get("movement_cost", 1)
	var passable = terrain_info.get("passable", true)

	if def_bonus > 0:
		effects_text += "+%d Defense\n" % def_bonus
	if res_bonus > 0:
		effects_text += "+%d Resistance\n" % res_bonus
	
	# Menggunakan %+d untuk menampilkan tanda + atau -
	if avoid_bonus != 0:
		effects_text += "%+d%% Avoid\n" % avoid_bonus
	
	if healing > 0:
		effects_text += "Heal %d%% HP/Turn\n" % healing
	if movement_cost > 1:
		effects_text += "Move Cost: %d\n" % movement_cost
	if not passable:
		effects_text += "IMPASSABLE\n"

	if effects_text.is_empty():
		effects_text = "No special effects"

	if effects_label:
		effects_label.text = effects_text.strip_edges()
		effects_label.add_theme_color_override("font_color", Color.LIGHT_BLUE)

	if description_label:
		description_label.text = terrain_info.get("description", "")
		description_label.add_theme_color_override("font_color", Color.WHITE)

	# PENTING: Panggil call_deferred untuk memastikan layout sudah dihitung
	call_deferred("resize_and_position", screen_position)
	
	show()
	is_showing = true

func hide_terrain_info():
	hide()
	is_showing = false

# FUNGSI BARU: Mengatur ukuran dan posisi
func resize_and_position(screen_position: Vector2):
	var content_size = $VBoxContainer.size
	
	# Atur ukuran panel utama agar sesuai dengan konten + padding
	custom_minimum_size = content_size + panel_padding
	
	# Ambil ukuran panel yang sudah diatur
	var panel_size = custom_minimum_size
	
	# Hitung posisi baru
	var new_position = screen_position + Vector2(20, -50)
	
	var screen_size = get_viewport().get_visible_rect().size
	if new_position.x + panel_size.x > screen_size.x:
		new_position.x = screen_size.x - panel_size.x - 10
	if new_position.y < 0:
		new_position.y = 10
	if new_position.y + panel_size.y > screen_size.y:
		new_position.y = screen_size.y - panel_size.y - 10
	
	position = new_position
