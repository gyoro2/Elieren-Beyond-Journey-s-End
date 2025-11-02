# Di dalam ActionMenu.gd

extends Control
signal action_selected(action_name: String)

@onready var btn_move   = $VBoxContainer/ButtonMove
@onready var btn_attack = $VBoxContainer/ButtonAttack
@onready var btn_item   = $VBoxContainer/ButtonItem
@onready var btn_defend = $VBoxContainer/ButtonDefend
@onready var btn_wait   = $VBoxContainer/ButtonWait
@onready var btn_seize  = $VBoxContainer/ButtonSeize

var current_unit: Unit = null
var seize_tile_pos: Vector2i

func _ready():
	btn_move.text = "Move"
	btn_seize.text = "Seize"
	btn_attack.text = "Attack"
	btn_item.text = "Item"
	btn_defend.text = "Defend"
	btn_wait.text = "Wait"

	btn_move.pressed.connect(func(): _on_button_pressed("Move"))
	btn_seize.pressed.connect(func(): _on_button_pressed("Seize"))
	btn_attack.pressed.connect(func(): _on_button_pressed("Attack"))
	btn_item.pressed.connect(func(): _on_button_pressed("Item"))
	btn_defend.pressed.connect(func(): _on_button_pressed("Defend"))
	btn_wait.pressed.connect(func(): _on_button_pressed("Wait"))

func _on_button_pressed(action_name: String):
	var button_click_sfx = "res://Source/Sound/Pilih.mp3" 
	AudioManager.play_sfx(button_click_sfx)
	print("Action selected: ", action_name)
	emit_signal("action_selected", action_name)
	
	# Menu harus disembunyikan untuk semua aksi kecuali "Item"
	if action_name != "Item":
		hide_menu()

func show_actions(unit: Unit, screen_position: Vector2, seize_tile_pos_arg: Vector2i):
	current_unit = unit
	seize_tile_pos = seize_tile_pos_arg

	# Tentukan ukuran panel
	var menu_size = get_rect().size
	# Tentukan ukuran jendela
	var viewport_size = get_viewport().get_visible_rect().size

	# Atur posisi awal panel di sisi kanan unit
	var pos = screen_position + Vector2(unit.get_global_rect().size.x, 0)

	# --- LOGIKA PERBAIKAN: SESUAIKAN POSISI JIKA KELUAR DARI LAYAR ---

	# 1. Jika panel akan keluar dari batas kanan, pindahkan ke kiri unit
	if pos.x + menu_size.x > viewport_size.x:
		pos.x = screen_position.x - menu_size.x

	# 2. Jika panel akan keluar dari batas bawah, pindahkan ke atas unit
	if pos.y + menu_size.y > viewport_size.y:
		pos.y = screen_position.y - menu_size.y
	
	# Atur posisi final
	global_position = pos
	visible = true

	# --- LOGIKA MENAMPILKAN TOMBOL AKSI ---
	if unit.has_moved:
		btn_move.visible = false
	else:
		btn_move.visible = true

	if unit.equipped_weapon != null:
		btn_attack.visible = is_enemy_in_range(unit)
	else:
		btn_attack.visible = false

	btn_item.visible = unit.items.size() > 0
	
	btn_wait.visible = true
	btn_defend.visible = true
	
	# Logika pengecekan seize tile
	btn_seize.visible = (unit.grid_position == seize_tile_pos)

func hide_menu():
	visible = false

func is_enemy_in_range(unit: Unit) -> bool:
	if unit == null:
		return false
	if unit.equipped_weapon == null:
		return false

	var range: int = int(unit.equipped_weapon.range)
	var unit_tile: Vector2i = unit.grid_position

	for enemy in get_tree().get_nodes_in_group("Enemies"):
		if not (enemy is Unit):
			continue
		if enemy.is_player_controlled:
			continue
		if enemy == unit:
			continue

		var enemy_tile: Vector2i = enemy.grid_position
		var dx: int = abs(unit_tile.x - enemy_tile.x)
		var dy: int = abs(unit_tile.y - enemy_tile.y)
		var dist: int = dx + dy

		if dist <= range and dist > 0:
			return true
	return false
