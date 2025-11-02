extends Node2D

@onready var gridmap = $Gridmap
@onready var action_menu = $ActionMenu
@onready var unit_status_panel = $UnitStatusPanel
@onready var units_node = $Units
@onready var move_range_tiles = $MoveRangeTiles
@onready var attack_range_tiles = $AttackRangeTiles
@onready var weapon_select_menu = $WeaponSelectMenu
@onready var item_select_menu = $ItemSelectMenu
@onready var combat_ui = $CombatUI
@onready var end_turn_panel = $EndTurnPanel
@onready var terrain_manager = $TerrainManager
@onready var terrain_info_panel = $TerrainInfoPanel
@onready var battle_forecast_ui = $BattleForecastUI
@onready var game_camera = $Camera2D
@onready var turn_transition_panel = $TurnTransitionPanel
@onready var mission_panel = $MissionPanel
@onready var winning_board = $WinningBoard
@onready var defeated_board = $DefeatedBoard
@onready var objective_tiles = $ObjectiveTiles 

const AIController = preload("res://Source/Scene/AIController.gd")
@onready var ai_controller = AIController.new()

var potential_target: Unit = null
var ai_algorithm: String = "Minimax" # default

var elairen_scene = preload("res://Source/Scene/Elairen.tscn")
var skeleton_scene = preload("res://Source/Scene/Skeleton.tscn")
var seraphel_scene = preload("res://Source/Scene/Seraphel.tscn")
var liora_scene = preload("res://Source/Scene/Liora.tscn")
var demon_scene = preload("res://Source/Scene/Demon.tscn")
var lich_scene = preload("res://Source/Scene/Lich.tscn")

#Turn
var is_player_turn := true
var turn_units: Array[Unit] = []
var all_units: Array = []
var current_turn_index := 0
var is_ai_processing_turn: bool = false
var ai_units_to_process: Array[Unit] = []
var is_waiting_for_ai_action: bool = false

const MOVE_TILE_ID = 0
const ATTACK_TILE_ID = 1

# CRITICAL: Get tile size from the actual tilemap
var TILE_SIZE: int
var is_animating: bool = false

#MObjektif
var mission_objective: String = "Seize" # Misi baru: menguasai tempat
var seize_tile: Vector2i = Vector2i(17, 0) # Petak yang harus dikuasai (hanya jika objektifnya "Seize")
var is_game_over: bool = false
var is_victory: bool = false

# Key unggul terhadap Value.
const WEAPON_ADVANTAGE = {
	# Aturan Fisik
	"Sword": "Axe",
	"Axe": "Lance",
	"Lance": "Sword",
	# Aturan Sihir (Trinity of Magic)
	"Sorcery": "Miracle",
	"Miracle": "Hex",
	"Hex": "Sorcery"
}

# Nilai bonus dan penalti tetap sama. Anda bisa mengubahnya jika mau.
const ADVANTAGE_DAMAGE_BONUS = 2
const ADVANTAGE_ACCURACY_BONUS = 15

#Found Info
var found_info: Dictionary = {}
var turn_order: Array = []     # daftar unit dalam urutan giliran
var current_turn: int = 0      # indeks giliran unit aktif

# Unit management arrays
var player_unit_scenes = []
var enemy_unit_scenes = []
var player_spawn_positions = []
var enemy_spawn_positions = []
var player_units = []
var enemy_units = []

var current_turn_units: Array[Unit] = []
var current_unit_index: int = 0

var selected_unit = null
var is_action_mode: bool = false
var current_action: String = ""
var pending_attack_target: Vector2i
var attack_target_unit = null
var selected_weapon = null  # Weapon yang dipilih untuk attack

# Combat system variables
var is_combat_active: bool = false
var combat_attacker = null
var combat_defender = null

func _ready():
	print("🗺 === GAMESCENE INITIALIZATION (Metode 2) ===")

	if ai_controller:
		ai_controller.game_scene = self
		print("✔ AI Controller connected to GameScene")

	if gridmap and gridmap.tile_set:
		TILE_SIZE = gridmap.tile_set.tile_size.x
	else:
		TILE_SIZE = 64
	print("✔ TILE_SIZE set to: ", TILE_SIZE)

	if terrain_manager:
		terrain_manager.gridmap = gridmap
		print("✔ Gridmap reference sent to TerrainManager")

	action_menu.hide()
	unit_status_panel.hide()
	item_select_menu.hide()
	end_turn_panel.hide()
	battle_forecast_ui.hide()
	mission_panel.hide()
	winning_board.hide()
	defeated_board.hide()
	
	if objective_tiles:
		objective_tiles.hide()
	
	action_menu.action_selected.connect(_on_action_selected)
	item_select_menu.item_used.connect(_on_item_used)
	if end_turn_panel:
		end_turn_panel.end_turn_pressed.connect(_on_end_turn_selected)
		end_turn_panel.back_to_menu_pressed.connect(_on_back_to_menu_selected)
		end_turn_panel.algorithm_selected.connect(_on_ai_algorithm_selected)
	
	print("\n⚔ Starting unit spawning...")
	
	var spawned_units = []

	# --- HANYA ADA SATU BLOK SPAWNING UNIT ---
	print("\n⚔ Starting unit spawning for Seize mission...")
	
	spawned_units.append(spawn_unit(elairen_scene, Vector2i(3, 10), true))
	spawned_units.append(spawn_unit(seraphel_scene, Vector2i(4, 10), true))
	spawned_units.append(spawn_unit(liora_scene, Vector2i(5, 10), true))

	spawned_units.append(spawn_unit(skeleton_scene, Vector2i(17, 1), false))
	spawned_units.append(spawn_unit(skeleton_scene, Vector2i(16, 1), false))
	spawned_units.append(spawn_unit(demon_scene, Vector2i(17, 0), false))
	spawned_units.append(spawn_unit(lich_scene, Vector2i(9, 6), false))
	
	spawned_units.append(spawn_unit(skeleton_scene, Vector2i(8, 3), false))
	spawned_units.append(spawn_unit(demon_scene, Vector2i(7, 3), false))
	spawned_units.append(spawn_unit(lich_scene, Vector2i(7, 7), false))
	spawned_units.append(spawn_unit(skeleton_scene, Vector2i(10, 5), false))

	for unit in spawned_units:
		if unit.has_signal("stats_changed"):
			unit.stats_changed.connect(_on_unit_stats_changed)
			
	_update_mission_panel()
	
	# Panggil fungsi highlight_objective() di sini
	highlight_objective()

	print("✔ All units spawned and positioned!")
	print("=== GAMESCENE READY COMPLETE ===\n")

# Tambahkan fungsi baru ini di GameScene.gd
func _update_mission_panel():
	mission_panel.show_mission_info(
		"Seize The ",  # Judul misi baru
		"Take the enemy's stronghold by force",  # Deskripsi misi
		"Seize tile: %d, %d" % [seize_tile.x, seize_tile.y] # Kondisi yang harus dipenuhi
	)

func setup_default_spawn_positions():
	print("Ã°Å¸â€”ÂºÃ¯Â¸Â  Setting up default spawn positions...")
	
	player_spawn_positions.clear()
	enemy_spawn_positions.clear()
	
	player_spawn_positions = [
		Vector2i(2, 2),
		Vector2i(3, 2),
		Vector2i(1, 3),
		Vector2i(4, 3)
	]
	
	enemy_spawn_positions = [
		Vector2i(8, 6),
		Vector2i(9, 5),
		Vector2i(7, 7),
		Vector2i(10, 
6)
	]
	
	print("Ã¢Å“â€¦ Default spawn positions set:")
	print("  Player spawns: ", player_spawn_positions)
	print("  Enemy spawns: ", enemy_spawn_positions)

func _connect_signals():
	if action_menu.has_signal("action_selected"):
		action_menu.connect("action_selected", Callable(self, "_on_action_selected"))
	if weapon_select_menu.has_signal("weapon_selected"):
		weapon_select_menu.connect("weapon_selected", Callable(self, "_on_weapon_selected"))

# === POSITIONING FUNCTIONS (kept from original) ===

func grid_to_world_position_perfect(grid_pos: Vector2i) -> Vector2:
	var world_pos: Vector2
	
	if gridmap and gridmap.tile_set:
		world_pos = gridmap.map_to_local(grid_pos)
		print("Ã°Å¸Å½Â¯ Grid ", grid_pos, " -> World ", world_pos, " (TileMap conversion)")
	else:
		world_pos = Vector2(
			grid_pos.x * TILE_SIZE + (TILE_SIZE / 2.0),
			grid_pos.y * TILE_SIZE + (TILE_SIZE / 2.0)
		)
		print("Ã°Å¸Å½Â¯ Grid ", grid_pos, " -> World ", world_pos, " (Manual conversion)")
	
	return world_pos
func world_to_grid_position_perfect(world_pos: Vector2) -> Vector2i:
	var grid_pos: Vector2i
	
	if gridmap and gridmap.tile_set:
		grid_pos = gridmap.local_to_map(world_pos)
	else:
		# FIX 4: Menggunakan roundi untuk konversi float ke int tanpa kehilangan presisi.
		grid_pos = Vector2i(
			roundi((world_pos.x - TILE_SIZE/2.0) / TILE_SIZE),
			roundi((world_pos.y - TILE_SIZE/2.0) / TILE_SIZE)
		)
	
	return grid_pos

func _on_unit_stats_changed(unit: Unit):
	if selected_unit == unit:
		unit_status_panel.show_unit_info(unit)

func fix_all_unit_positions_immediately():
	print("\nÃ¢Å¡Â¡ === IMMEDIATE POSITION FIX ===")
	
	# FIX 2: Mengganti nama variabel lokal untuk menghindari konflik dengan variabel global `all_units`.
	var local_all_units = []
	if units_node:
		local_all_units.append_array(units_node.get_children())
	
	for unit in local_all_units:
		print("Ã°Å¸â€ Â§ Fixing unit: ", unit.name)
		
		var target_grid = Vector2i(2, 2)
		if "grid_position" in unit and unit.grid_position != Vector2i(0, 0):
			target_grid = unit.grid_position
		elif "tile_pos" in unit and unit.tile_pos != Vector2i(0, 0):
			target_grid = unit.tile_pos
		else:
			if "is_player_controlled" in unit and unit.is_player_controlled:
				target_grid = player_spawn_positions[0] if player_spawn_positions.size() > 0 else Vector2i(2, 2)
			else:
				target_grid = enemy_spawn_positions[0] if enemy_spawn_positions.size() > 0 else Vector2i(8, 6)
		
		print("  Target grid: ", target_grid)
		
		if is_valid_spawn_position(target_grid):
			var perfect_world_pos = grid_to_world_position_perfect(target_grid)
			unit.position = perfect_world_pos
			
			if "tile_size" in unit:
				unit.tile_size = TILE_SIZE
			if "auto_position" in unit:
				unit.auto_position = false
			if "grid_position" in unit:
				unit.grid_position = target_grid
			if "tile_pos" in unit:
				unit.tile_pos = target_grid
			
			print("  Ã¢Å“â€¦ Fixed to world position: ", perfect_world_pos)
			print("  Grid: ", target_grid)
		else:
			print("  Ã¢Å¡ Ã¯Â¸Â  Invalid spawn position, using fallback")
			var fallback_pos = Vector2i(2, 2) if "is_player_controlled" in unit and unit.is_player_controlled else Vector2i(8, 6)
			var perfect_world_pos = grid_to_world_position_perfect(fallback_pos)
			unit.position = perfect_world_pos
			if "grid_position" in unit:
				unit.grid_position = fallback_pos
			if "tile_pos" in unit:
				unit.tile_pos = fallback_pos
	
	print("Ã¢Å¡Â¡ Immediate fix complete!")
	print("=== END IMMEDIATE FIX ===\n")

func is_valid_spawn_position(grid_pos: Vector2i) -> bool:
	if not gridmap:
		return true
	
	var cell_source_id = gridmap.get_cell_source_id(0, grid_pos)
	return cell_source_id < 0 or is_walkable_tile(cell_source_id)

func is_walkable_tile(source_id: int) -> bool:
	var walkable_tiles = [0, 1, 2]
	return source_id in walkable_tiles

func spawn_player_units():
	print("Ã°Å¸Â§Â  Spawning player units from arrays...")
	for i in range(player_unit_scenes.size()):
		if i >= player_spawn_positions.size():
			print("Ã¢Å¡ Ã¯Â¸Â  Not enough spawn positions for player 
unit ", i)
			break
			
		var scene = player_unit_scenes[i]
		var unit = scene.instantiate()
		var grid_pos = player_spawn_positions[i]
		
		if not is_valid_spawn_position(grid_pos):
			print("Ã¢Å¡ Ã¯Â¸Â  Invalid spawn position ", grid_pos, ", finding alternative...")
			grid_pos = find_nearest_valid_position(grid_pos)
		
		setup_unit_perfect(unit, grid_pos)
		
		if units_node:
			units_node.add_child(unit)
		else:
			add_child(unit)
		
		player_units.append(unit)
		
		print("Ã¢Å“â€¦ Player unit spawned: ", unit.name, " at ", grid_pos)

func spawn_enemy_units():
	print("Ã°Å¸Â§Å¸ Spawning enemy units from arrays...")
	for i in range(enemy_unit_scenes.size()):
		if i >= enemy_spawn_positions.size():
			print("Ã¢Å¡ Ã¯Â¸Â  Not enough spawn positions for enemy unit ", i)
			break
			
		var scene = enemy_unit_scenes[i]
		var unit = scene.instantiate()
		var grid_pos = enemy_spawn_positions[i]
		
		if not is_valid_spawn_position(grid_pos):
			print("Ã¢Å¡ Ã¯Â¸Â  Invalid spawn position ", grid_pos, ", finding alternative...")
			grid_pos = find_nearest_valid_position(grid_pos)
		
		setup_unit_perfect(unit, grid_pos)
		
		if units_node:
			units_node.add_child(unit)
		else:
			add_child(unit)
		
		enemy_units.append(unit)
		
		print("Ã¢Å“â€¦ Enemy unit spawned: ", unit.name, " at ", grid_pos)

func find_nearest_valid_position(start_pos: Vector2i) -> Vector2i:
	var search_radius = 5
	
	for radius in range(search_radius + 1):
		for x in range(-radius, radius + 1):
			for y in range(-radius, radius + 1):
				if abs(x) == radius or abs(y) == radius or (x == 0 and y == 0):
					var test_pos = start_pos + Vector2i(x, y)
					if is_valid_spawn_position(test_pos):
						print("Found valid position at: ", test_pos)
						return test_pos
	
	print("No valid position found, using default")
	return Vector2i(2, 2)

# Ganti seluruh fungsi spawn_unit Anda dengan yang ini di GameScene.gd

func spawn_unit(scene: PackedScene, grid_pos: Vector2i, is_player: bool = true) -> Unit:
	var unit_instance: Unit = scene.instantiate()
	units_node.add_child(unit_instance)

	# Set posisi
	unit_instance.grid_position = grid_pos
	unit_instance.position = gridmap.map_to_local(grid_pos)

	# Flag & status awal
	unit_instance.is_player_controlled = is_player
	unit_instance.turn_active = false
	unit_instance.has_acted = false

	# Debug
	var unit_type = "Player" if is_player else "Enemy"
	print("=== UNIT INITIALIZATION ===")
	print("Unit:", unit_instance.unit_name, "Type:", unit_type) # Menggunakan .unit_name untuk konsistensi

	# Masukkan unit ke grup yang benar ("Players" atau "Enemies")
	assign_unit_group(unit_instance)

	# --- PERBAIKAN MASALAH 2 DI SINI ---
	# Hubungkan sinyal 'unit_died' dari setiap unit yang dibuat
	# ke fungsi '_on_unit_died' di GameScene ini.
	# Ini adalah langkah kunci agar GameScene tahu saat unit dikalahkan.
	if not unit_instance.unit_died.is_connected(_on_unit_died):
		unit_instance.unit_died.connect(_on_unit_died)
	# ======================================

	# Masukkan ke dalam daftar array unit
	all_units.append(unit_instance)
	if is_player:
		player_units.append(unit_instance)
	else:
		enemy_units.append(unit_instance)
	
	return unit_instance

# Di dalam GameScene.gd, perbarui fungsi _on_unit_died

# Di dalam GameScene.gd, perbarui fungsi _on_unit_died

func _on_unit_died(unit: Unit):
	print("GameScene menerima sinyal kematian dari: ", unit.unit_name)

	# --- LOGIKA REVIVE UNIK UNTUK SKELETON ---
	if is_instance_valid(unit) and unit.unit_type == "Skeleton" and unit.revive_count > 0:
		unit.revive_count -= 1
		print("Skeleton bangkit kembali!")
		unit.hp = int(unit.max_hp * 0.5) # HP kembali 50%
		
		# Perbaikan: Konversi grid_position ke world position
		unit.position = grid_to_world_position_perfect(unit.grid_position)
		
		# Buat unit terlihat kembali dengan efek visual
		unit.modulate.a = 0 # Atur alpha ke 0 (transparan)
		var tween = create_tween()
		tween.tween_property(unit, "modulate:a", 1.0, 0.5) # Fade in
		
		return # Jangan lanjutkan ke logika kematian
	# ---

	if unit.is_player_controlled:
		if player_units.has(unit):
			player_units.erase(unit)
	else:
		if enemy_units.has(unit):
			enemy_units.erase(unit)

	if potential_target == unit:
		potential_target = null

	if turn_order.has(unit):
		turn_order.erase(unit)
	
	# Hapus unit dari scene hanya jika tidak dibangkitkan
	if is_instance_valid(unit):
		unit.queue_free()

	_update_mission_panel()
	check_victory_conditions()

func setup_unit_perfect(unit: Node, grid_pos: Vector2i):
	print("\nÃ°Å¸â€ Â§ SETTING UP UNIT:", unit.name)
	
	if "auto_position" in unit:
		unit.auto_position = false
	
	if "tile_size" in unit:
		unit.tile_size = TILE_SIZE
	
	if "grid_position" in unit:
		unit.grid_position = grid_pos
	if "tile_pos" in unit:
		unit.tile_pos = grid_pos
	
	var perfect_world_pos = grid_to_world_position_perfect(grid_pos)
	unit.position = perfect_world_pos
	
	if unit.has_method("set_perfect_grid_position"):
		unit.set_perfect_grid_position(grid_pos, gridmap if gridmap else move_range_tiles)
	
	assign_unit_group(unit)
	
	print("Perfect Position:", unit.position)
	print("Grid:", grid_pos)
	print("Tile Size:", TILE_SIZE)
	print("Ã¢Å“â€¦ Perfect setup complete\n")

func assign_unit_group(unit: Node):
	if not unit.has_method("get"):
		print("Ã¢Å¡ Ã¯Â¸Â  Unit doesn't support property checking")
		return
		
	if not ("is_player_controlled" in unit):
		print("Ã¢Å¡ Ã¯Â¸Â  Unit doesn't have is_player_controlled property")
		return
		
	if unit.is_player_controlled:
		unit.add_to_group("Players")
		print("Ã°Å¸Â§Â  Player unit: ", unit.name)
	else:
		unit.add_to_group("Enemies")
		print("Ã°Å¸Â§Å¸ Enemy unit: ", unit.name)

func apply_terrain_effects_to_unit(unit: Unit, grid_pos: Vector2i):
	if not unit or not terrain_manager:
		return

	var terrain_info = terrain_manager.get_terrain_info(grid_pos)
	# Panggil fungsi di Unit.gd yang akan menangani semua logika penerapan dan reset
	unit.apply_terrain_effect(terrain_info)

# === INPUT HANDLING ===

# Di dalam GameScene.gd

func _input(event):
	# Jika tombol Esc ditekan, sembunyikan semua panel
	if event.is_action_pressed("ui_cancel"):
		_hide_all_panels()
		if selected_unit:
			deselect_unit()
		return
	
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if get_viewport().gui_get_focus_owner() != null:
				return
			_handle_left_click()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_handle_right_click()

# Ganti fungsi ini di GameScene.gd

func _handle_left_click():
	# PENJAGA UTAMA: Jika ada animasi, jangan proses klik sama sekali.
	if is_animating:
		return

	# BAGIAN 1: MENANGANI AKSI (SETELAH MEMILIH DARI MENU)
	if is_action_mode:
		if current_action == "Move":
			var clicked_tile = gridmap.local_to_map(get_global_mouse_position())
			# Cek apakah tile yang diklik ada di dalam jangkauan
			if move_range_tiles.get_cell_source_id(0, clicked_tile) != -1:
				clear_range_tiles()
				await move_unit_to_tile_perfect(selected_unit, clicked_tile)
			else:
				# Jika klik di luar jangkauan, batalkan aksi.
				deselect_unit()
			return

		elif current_action == "Attack":
			# --- LOGIKA PERBAIKAN UTAMA DI SINI ---
			# Periksa apakah target masih valid sebelum mencoba menyerang.
			if potential_target and is_instance_valid(potential_target):
				battle_forecast_ui.hide_forecast()
				await execute_battle_and_cleanup(selected_unit, potential_target, selected_unit.equipped_weapon)
			else:
				#Jika target tidak valid atau tidak ada, batalkan aksi.
				deselect_unit()
			return

	# BAGIAN 2: MEMILIH UNIT (JIKA BELUM ADA AKSI)
	else:
		var clicked_unit = _get_unit_under_mouse()
		if clicked_unit and clicked_unit.is_player_controlled and not clicked_unit.has_acted:
			select_unit(clicked_unit)

func _handle_right_click():
	is_action_mode = false
	current_action = ""
	clear_range_tiles()

	var clicked = _get_unit_under_mouse()
	if clicked:
		unit_status_panel.show_unit_info(clicked)
		action_menu.hide()
	else:
		if end_turn_panel:
			end_turn_panel.show()
		else:
			print("Ã¢Å¡ Ã¯Â¸Â  end_turn_panel not found!")
		
		unit_status_panel.hide_panel()
		action_menu.hide()

func select_unit(unit: Unit):
	if not unit or unit.has_acted:
		return

	if selected_unit:
		deselect_unit()

	_hide_all_panels()
	
	selected_unit = unit
	var offset = Vector2(TILE_SIZE, 0)
	var menu_position = unit.global_position + offset
	
	# Ganti baris ini:
	# action_menu.show_actions(unit, menu_position)
	
	# Dengan baris ini:
	action_menu.show_actions(unit, menu_position, seize_tile) # <--- MENGIRIMKAN KOORDINAT
	
	unit_status_panel.show_unit_info(unit)

func get_movement_cost(pos: Vector2i) -> int:
	var info = terrain_manager.get_terrain_info(pos)
	if info.is_empty():
		return 1
	if not info.get("passable", true):
		return INF
	return info.get("movement_cost", 1)

func _get_unit_under_mouse():
	var mouse_pos = get_viewport().get_mouse_position()
	
	if units_node:
		for unit in units_node.get_children():
			if _is_mouse_over_unit(unit, mouse_pos):
				return unit
	
	for unit in player_units + enemy_units:
		if _is_mouse_over_unit(unit, mouse_pos):
			return unit
	
	return null

func _is_mouse_over_unit(unit: Node, mouse_pos: Vector2) -> bool:
	if not unit.has_node("CollisionShape2D"):
		return false
	
	var collision = unit.get_node("CollisionShape2D")
	if collision and collision.shape is RectangleShape2D:
		var shape = collision.shape as RectangleShape2D
		var extents = shape.extents
		# FIX 5: Mengganti nama variabel lokal untuk menghindari konflik dengan properti dari base class.
		var unit_global_position = unit.global_position
		var rect = Rect2(unit_global_position - extents, extents * 2)
		return rect.has_point(mouse_pos)
	
	return false

# Di dalam GameScene.gd

# Ganti fungsi _get_unit_on_tile yang sudah ada dengan kode ini
func _get_unit_on_tile(tile_pos: Vector2i):
	var all_units = player_units + enemy_units

	for unit in all_units:
		if is_instance_valid(unit) and "grid_position" in unit and unit.grid_position == tile_pos:
			return unit

	return null

func _unit_is_on_tile(unit: Node, tile_pos: Vector2i) -> bool:
	if "grid_position" in unit:
		return unit.grid_position == tile_pos
	elif "tile_pos" in unit:
		return unit.tile_pos == tile_pos
	return false

func get_tile_under_mouse_perfect() -> Vector2i:
	var mouse_pos = get_global_mouse_position()
	var tile_pos = world_to_grid_position_perfect(mouse_pos)
	
	print("Ã°Å¸â€“Â±Ã¯Â¸Â  Mouse pos: ", mouse_pos, " -> Tile: ", tile_pos)
	
	if current_action == "Attack":
		if attack_range_tiles and attack_range_tiles.get_cell_source_id(0, tile_pos) == ATTACK_TILE_ID:
			return tile_pos
	elif current_action == "Move":
		if move_range_tiles and move_range_tiles.get_cell_source_id(0, tile_pos) == MOVE_TILE_ID:
			return tile_pos
	elif current_action == "SelectWeapon":
		return tile_pos
	return Vector2i(-1, -1)
	
# === MOVEMENT SYSTEM ===
# Di dalam GameScene.gd

# Di dalam GameScene.gd

# Ganti seluruh fungsi `move_unit_to_tile_perfect` dengan kode ini.
func move_unit_to_tile_perfect(unit_to_move: Unit, target_tile: Vector2i):
	if not unit_to_move:
		return

	is_animating = true
	
	# Perbaikan: Menggunakan fungsi pathfinding yang baru
	var path_to_follow = _calculate_path(unit_to_move.grid_position, target_tile)
	
	if unit_to_move.has_method("move_along_path"):
		await unit_to_move.move_along_path(path_to_follow)
	
	unit_to_move.grid_position = target_tile
	
	is_animating = false
	apply_terrain_effects_to_unit(unit_to_move, target_tile)
	
	if unit_to_move.is_player_controlled:
		unit_to_move.has_moved = true
		is_action_mode = false
		current_action = ""
		
		# --- BARIS INI YANG HARUS DIPERBAIKI ---
		action_menu.show_actions(unit_to_move, unit_to_move.global_position + Vector2(TILE_SIZE, 0), seize_tile)
	else:
		unit_to_move.mark_as_acted()

func move_unit_to_tile(unit: Unit, tile: Vector2i) -> void:
	# Kalau tile sudah ditempati, cari tile kosong terdekat
	if is_tile_occupied(tile):
		tile = find_nearest_free_tile(tile)

	unit.position = gridmap.map_to_local(tile)
	unit.current_tile = tile
	unit.has_moved = true

func _on_action_selected(action_name: String):
	if not selected_unit: return

	action_menu.hide()

	if action_name == "Move" or action_name == "Attack":
		current_action = action_name
		is_action_mode = true
		if action_name == "Move": show_move_range(selected_unit)
		elif action_name == "Attack": show_attack_range(selected_unit)
			
	elif action_name == "Item":
		item_select_menu.show_items(selected_unit, selected_unit.global_position)
	
	elif action_name == "Wait":
		selected_unit.mark_as_acted()
		deselect_unit()
		if all_player_units_acted():
			end_turn()
			
	elif action_name == "Defend":
		selected_unit.start_defend()
		selected_unit.mark_as_acted()
		deselect_unit()
		if all_player_units_acted():
			end_turn()

	elif action_name == "Seize":
		# Logika debugging untuk memastikan posisi unit
		print("--- MEMERIKSA AKSI SEIZE ---")
		print("Posisi unit yang dipilih: ", selected_unit.grid_position)
		print("Koordinat seize_tile: ", seize_tile)
		
		# Cek apakah posisi unit sama persis dengan posisi seize
		if selected_unit.grid_position == seize_tile:
			print("✅ Posisi cocok! Memeriksa kondisi kemenangan.")
			check_victory_conditions()
			selected_unit.mark_as_acted()
		else:
			print("❌ Gagal Seize. Posisi tidak cocok.")
			# Tampilkan pesan error ke pemain jika perlu
			# Anda bisa tambahkan kode di sini untuk memberi tahu pemain

func handle_action(action_name: String):
	if not selected_unit:
		print("No unit selected!")
		return
	print("Handling action: ", action_name)
	
	clear_range_tiles()
	
	match action_name:
		"Move":
			show_move_range(selected_unit)
			current_action = "Move"
			is_action_mode = true
			action_menu.hide()
		"Attack":
			# Check if unit has weapons
			if not selected_unit.weapon_list or selected_unit.weapon_list.size() == 0:
				print("Ã¢ÂÅ’ No weapons available!")
				return
			
			# Check if there are enemies in range
			if not has_enemies_in_attack_range(selected_unit):
				print("Ã¢ÂÅ’ No enemies in attack range!")
				return
			
			show_attack_range(selected_unit)
			current_action = "Attack"
			is_action_mode = true
			action_menu.hide()
		"Item":
			if "items" in selected_unit and selected_unit.items.size() == 0:
				print("No items available!")
				return
			var offset = Vector2(120, 0)
			var menu_pos = selected_unit.global_position + offset
			item_select_menu.show_items(selected_unit, menu_pos)
			current_action = "Item"
			is_action_mode = true
			action_menu.hide()
		"Defend":
			print("Defend action executed")
			if selected_unit.has_method("apply_defend_bonus"):
				selected_unit.apply_defend_bonus()
			current_action = ""
			is_action_mode = false
			action_menu.hide()
		"Wait":
			print("Wait action executed")
			current_action = ""
			is_action_mode = false
			action_menu.hide()
		_:
			print("Unknown action: ", action_name)
			current_action = ""
			is_action_mode = false
			action_menu.hide()

func has_enemies_in_attack_range(unit) -> bool:
	"""Check if there are any enemies within attack range"""
	var unit_grid = Vector2i(0, 0)
	if "grid_position" in unit:
		unit_grid = unit.grid_position
	elif "tile_pos" in unit:
		unit_grid = unit.tile_pos
	
	var attack_range = 1
	if "atr" in unit:
		attack_range = unit.atr
	elif unit.equipped_weapon and "range" in unit.equipped_weapon:
		attack_range = unit.equipped_weapon.range
	
	# Get all enemy units
	var enemies = []
	if unit.is_player_controlled:
		enemies = enemy_units
	else:
		enemies = player_units
	
	for enemy in enemies:
		var enemy_grid = Vector2i(0, 0)
		if "grid_position" in enemy:
			enemy_grid = enemy.grid_position
		elif "tile_pos" in enemy:
			enemy_grid = enemy.tile_pos
		
		var distance = abs(unit_grid.x - enemy_grid.x) + abs(unit_grid.y - enemy_grid.y)
		if distance <= attack_range:
			return true
	
	return false

# === RANGE DISPLAY ===
func show_move_range(unit: Unit):
	if not unit:
		return

	print("\n[Menampilkan Jangkauan Gerak untuk: %s]" % unit.unit_name)
	move_range_tiles.clear()

	var start_pos = unit.grid_position
	var move_points = unit.mov

	var frontier = [start_pos]
	var cost_so_far = {start_pos: 0}

	var i = 0
	while i < frontier.size():
		var current_pos = frontier[i]
		i += 1

		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next_pos = current_pos + direction

			var map_rect = Rect2i(gridmap.get_used_rect().position, gridmap.get_used_rect().size)
			if not map_rect.has_point(next_pos):
				continue

			var terrain_info = terrain_manager.get_terrain_info(next_pos)
			var movement_cost = terrain_info.get("movement_cost", 1)
			if not terrain_info.get("passable", true):
				movement_cost = 999

			var new_cost = cost_so_far[current_pos] + movement_cost
			var unit_on_tile = _get_unit_on_tile(next_pos)
			
			# --- LOGIKA PERBAIKAN UTAMA DI SINI ---
			var is_blocked = false
			if unit_on_tile != null:
				# Sebuah petak diblokir jika ditempati oleh musuh
				if unit_on_tile.is_player_controlled != unit.is_player_controlled:
					is_blocked = true
				# Jika unit di petak adalah unit teman, anggap sebagai petak yang bisa dilewati
				else:
					is_blocked = false
			
			if new_cost <= move_points and not is_blocked:
				if not cost_so_far.has(next_pos) or new_cost < cost_so_far[next_pos]:
					cost_so_far[next_pos] = new_cost
					frontier.append(next_pos)

   # Logika ini akan memfilter petak yang ditempati unit teman agar tidak menjadi tujuan akhir.
	for pos in cost_so_far.keys():
		var unit_at_pos = _get_unit_on_tile(pos)
		# Menampilkan petak kosong atau yang ditempati musuh.
		if unit_at_pos == null or unit_at_pos.is_player_controlled != unit.is_player_controlled:
			if pos != start_pos:
				move_range_tiles.set_cell(0, pos, MOVE_TILE_ID, Vector2i(0, 0))

	print("Jangkauan gerak selesai dihitung.")

func show_attack_range(unit):
	attack_range_tiles.clear()
	
	if unit.equipped_weapon == null:
		return
	
	# Ã°Å¸â€Â§ FIXED: Use single 'range' property instead of range_min/range_max
	var attack_range = unit.equipped_weapon.range if "range" in unit.equipped_weapon else 1
	var origin = unit.grid_position

	for x in range(-attack_range, attack_range + 1):
		for y in range(-attack_range, attack_range + 1):
			var pos = origin + Vector2i(x, y)
			var distance = abs(x) + abs(y)
			
			# Simple range check - if distance is within range, can attack
			if distance > 0 and distance <= attack_range:
				# Highlight all valid attack tiles
				attack_range_tiles.set_cell(0, pos, ATTACK_TILE_ID, Vector2(0, 0))

# Ganti fungsi is_tile_occupied_by_unit yang sudah ada dengan kode ini
func is_tile_occupied_by_unit(grid_pos: Vector2i) -> bool:
	"""Memeriksa apakah petak ditempati oleh unit."""
	var all_units = player_units + enemy_units
	for unit in all_units:
		if is_instance_valid(unit) and "grid_position" in unit and unit.grid_position == grid_pos:
			return true
	return false

# Tambahkan di dalam GameScene.gd
func is_tile_occupied(tile: Vector2i) -> bool:
	for u in all_units:
		if u.is_alive() and u.current_tile == tile:
			return true
	return false

func find_nearest_free_tile(target_tile: Vector2i) -> Vector2i:
	var visited = {}
	var queue = [target_tile]

	while queue.size() > 0:
		var tile = queue.pop_front()
		if not is_tile_occupied(tile):
			return tile

		for dir in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
			var next = tile + dir
			if not visited.has(next):
				visited[next] = true
				queue.append(next)
	
	return target_tile

func is_tile_vacant(grid_pos: Vector2i) -> bool:
	# Cek 1: Apakah petaknya bisa dilewati
	var terrain_info = terrain_manager.get_terrain_info(grid_pos)
	if not terrain_info.get("passable", true):
		return false
	
	# Cek 2: Apakah sudah ada unit lain di petak itu
	if _get_unit_on_tile(grid_pos) != null:
		return false
		
	return true

func clear_range_tiles():
	"""
	Membersihkan tilemap yang menampilkan jangkauan gerak dan serangan.
	"""
	if move_range_tiles:
		move_range_tiles.clear()
	if attack_range_tiles:
		attack_range_tiles.clear()

func highlight_attack_tile(grid_pos: Vector2i):
	if attack_range_tiles:
		attack_range_tiles.set_cell(0, grid_pos, ATTACK_TILE_ID, Vector2i(0, 0))

# === WEAPON & ITEM HANDLING ===

func _on_weapon_selected(weapon):
	# Check if the attacker and target are still valid
	if not selected_unit or not attack_target_unit:
		print("Attack cancelled: Attacker or target is missing.")
		deselect_unit() 
		return

	# Call our new, reliable function to handle everything else.
	execute_battle_and_cleanup(selected_unit, attack_target_unit, weapon)

# Tambahkan fungsi baru ini di dalam file GameScene.gd

func _get_weapon_triangle_bonus(attacker_weapon_type: String, defender_weapon_type: String) -> Dictionary:
	"""
	Menghitung bonus damage dan akurasi berdasarkan aturan weapon triangle.
	Mengembalikan sebuah Dictionary berisi bonus.
	"""
	var bonus = {"damage": 0, "accuracy": 0}

	# Cek apakah penyerang punya keunggulan
	if WEAPON_ADVANTAGE.get(attacker_weapon_type) == defender_weapon_type:
		print("--> Keunggulan Senjata! (+Bonus)")
		bonus.damage = ADVANTAGE_DAMAGE_BONUS
		bonus.accuracy = ADVANTAGE_ACCURACY_BONUS
	# Cek apakah penyerang punya kelemahan
	elif WEAPON_ADVANTAGE.get(defender_weapon_type) == attacker_weapon_type:
		print("--> Kelemahan Senjata! (-Bonus)")
		bonus.damage = -ADVANTAGE_DAMAGE_BONUS
		bonus.accuracy = -ADVANTAGE_ACCURACY_BONUS
	
	return bonus

# Tempelkan revisi final ini ke dalam GameScene.gd

# Di dalam GameScene.gd

func execute_battle_and_cleanup(attacker: Unit, defender: Unit, weapon: WeaponResource):
	print("--- Pertempuran Dimulai: %s vs %s ---" % [attacker.unit_name, defender.unit_name])
	
	var attacker_weapon_type = attacker.equipped_weapon.weapon_type if attacker.equipped_weapon else ""
	var defender_weapon_type = defender.equipped_weapon.weapon_type if defender.equipped_weapon else ""
	
	# --- FASE 1: SERANGAN AWAL ---
	print("\n[FASE 1: SERANGAN OLEH %s]" % attacker.unit_name)
	var bonus = _get_weapon_triangle_bonus(attacker_weapon_type, defender_weapon_type)
	
	var attacker_hit_rate = weapon.accuracy + (attacker.skl * 2) + (attacker.lck / 2) + bonus.accuracy
	
	var defender_avoid = defender.get_avoid()
	var final_hit_chance = clamp(attacker_hit_rate - defender_avoid, 0, 100)
	
	print("Peluang Kena: %s%%" % final_hit_chance)
	
	var hit_roll = randi_range(1, 100)
	if hit_roll <= final_hit_chance:
		var damage = 0
		
		var final_defender_def = defender.get_total_defense()
		var final_defender_res = defender.get_total_resistance()

		if weapon.is_magic:
			damage = weapon.power + attacker.mag - final_defender_res
		else:
			damage = weapon.power + attacker.str - final_defender_def
		
		damage += bonus.damage
		damage = max(damage, 0)
		print("%s menerima %d damage awal." % [defender.unit_name, damage])
		defender.take_damage(damage)
		
		# --- PERBAIKAN: LOGIKA LIFESTEAL UNTUK DEMON ---
		# Jika penyerang adalah Demon, ia akan menyembuhkan diri sebesar damage yang diberikan.
		if attacker.unit_type == "Demon":
			var healed_amount = damage # Asumsi lifesteal 100% dari damage
			attacker.heal(healed_amount)
			print("Demon menyembuhkan diri sebesar %d HP!" % healed_amount)
		# ---
		
	else:
		print("SERANGAN AWAL MELESET!")
		
	# --- FASE 2: SERANGAN BALASAN ---
	var distance = abs(defender.grid_position.distance_to(attacker.grid_position))
	if defender.hp > 0 and defender.equipped_weapon != null and distance <= defender.equipped_weapon.range:
		print("\n[FASE 2: SERANGAN BALASAN OLEH %s]" % defender.unit_name)
		
		var counter_bonus = _get_weapon_triangle_bonus(defender_weapon_type, attacker_weapon_type)
		var counter_weapon = defender.equipped_weapon
		
		var counter_hit_rate = counter_weapon.accuracy + (defender.skl * 2) + (defender.lck / 2) + counter_bonus.accuracy
		
		var attacker_avoid = attacker.get_avoid()
		var counter_hit_chance = clamp(counter_hit_rate - attacker_avoid, 0, 100)
		
		print("Peluang Kena Balasan: %s%%" % counter_hit_chance)
		
		var counter_hit_roll = randi_range(1, 100)
		if counter_hit_roll <= counter_hit_chance:
			var counter_damage = 0

			var final_attacker_def = attacker.get_total_defense()
			var final_attacker_res = attacker.get_total_resistance()
			
			if counter_weapon.is_magic:
				counter_damage = counter_weapon.power + defender.mag - final_attacker_res
			else:
				counter_damage = counter_weapon.power + defender.str - final_attacker_def
			
			counter_damage += counter_bonus.damage
			counter_damage = max(counter_damage, 0)
			print("%s menerima %d damage balasan." % [attacker.unit_name, counter_damage])
			attacker.take_damage(counter_damage)
		else:
			print("SERANGAN BALASAN MELESET!")
	
	# --- FASE 3: CLEANUP ---
	print("\n--- Pertempuran Selesai ---")
	
	attacker.mark_as_acted()
	
	if attacker.is_player_controlled:
		deselect_unit()
		if all_player_units_acted():
			end_turn()

func deselect_unit():
	"""
	Membatalkan pilihan unit, menyembunyikan semua menu, dan membersihkan tile jangkauan.
	"""
	print("Membatalkan pilihan unit dan membersihkan UI.")
	selected_unit = null
	is_action_mode = false
	current_action = ""
	
	# Perbaikan: Menyembunyikan SEMUA panel UI agar tidak ada yang tumpang tindih
	_hide_all_panels()
	
	clear_range_tiles()

func all_player_units_acted() -> bool:
	# Pengecekan Awal: Jika tidak ada unit pemain sama sekali di dalam array,
	# maka kita bisa anggap giliran mereka sudah selesai.
	if player_units.is_empty():
		return true

	# Loop melalui setiap unit di dalam array player_units.
	for unit in player_units:
		# Pengecekan Keamanan Berlapis:
		# 1. is_instance_valid(unit): Memastikan objek unit belum dihapus dari game
		#    (misalnya karena mati dan di-queue_free()). Ini mencegah game crash.
		# 2. unit.is_alive(): Fungsi custom Anda untuk mengecek apakah HP > 0.
		# 3. not unit.has_acted: Pengecekan utama, apakah unit ini belum beraksi.
		if is_instance_valid(unit) and unit.is_alive() and not unit.has_acted:
			# Jika kita menemukan SATU SAJA unit yang memenuhi ketiga syarat di atas,
			# itu berarti giliran pemain belum selesai. Kita bisa langsung
			# menghentikan fungsi dan mengembalikan nilai 'false'.
			return false
	
	# Jika loop selesai sepenuhnya tanpa pernah masuk ke kondisi 'if' di atas,
	# itu artinya SEMUA unit pemain yang valid dan hidup SUDAH beraksi.
	# Maka, giliran pemain selesai, dan kita mengembalikan 'true'.
	return true

func _on_item_used(item_name: String):
	#Klausul penjaga untuk memastikan ada unit yang dipilih
	if not selected_unit:
		print("⚠️ No selected unit when item was used")
		return

	#Logika Anda yang sudah bagus tetap di sini
	print("Item used signal received: ", item_name)
	var unit_name = selected_unit.unit_name if "unit_name" in selected_unit else selected_unit.name
	print("✅ %s used %s" % [unit_name, item_name])
	if selected_unit.has_method("play_use_item"):
		selected_unit.play_use_item()
	
	item_select_menu.hide()
	is_action_mode = false
	current_action = ""
	clear_range_tiles()
	
	# --- PERBAIKAN: TAMBAHKAN BLOK INI UNTUK MENGAKHIRI GILIRAN ---
	# Setelah item digunakan, giliran unit ini harus selesai.
	print("Mengakhiri giliran untuk: ", unit_name)
	selected_unit.mark_as_acted()
	deselect_unit()
	
	# Cek apakah semua unit pemain sudah beraksi untuk mengakhiri giliran pemain.
	if all_player_units_acted():
		end_turn()
	# ==========================================================

func start_combat(attacker, defender):
	print("COMBAT DIMULAI: %s vs %s" % [attacker.unit_name, defender.unit_name])
	
	# Ini adalah logika pertempuran yang sangat sederhana.
	# Anda bisa mengembangkannya untuk memanggil UI combat Anda.
	var damage = attacker.attack - defender.defense
	if damage < 1:
		damage = 1 # Serangan tidak boleh 0 atau minus
	
	defender.hp -= damage
	print("%s menerima %d damage, sisa HP: %d" % [defender.unit_name, damage, defender.hp])
	
	if defender.hp <= 0:
		print("%s telah dikalahkan!" % defender.unit_name)
		defender.queue_free() # Menghapus unit dari game

# === COMPLETE COMBAT SYSTEM - FIXED VERSION ===
func resolve_combat_with_counter(stats: Dictionary) -> Dictionary:
	"""Resolve combat including proper counter-attack logic"""
	var result = {
		"attacker_hits": [],
		"defender_hits": [],
		"attacker_crits": [],
		"defender_crits": [],
		"total_damage_to_defender": 0,
		"total_damage_to_attacker": 0,
		"defender_countered": false
	}
	
	print("\nÃ°Å¸Å½Â² === COMBAT RESOLUTION ===")
	
	# Attacker's first attack
	print("Ã°Å¸â€”Â¡Ã¯Â¸Â Attacker's first strike:")
	var hit_roll = randi() % 100
	var crit_roll = randi() % 100
	
	print("  Hit roll: %d vs %d%% hit rate" % [hit_roll, stats.hit_rate])
	
	if hit_roll < stats.hit_rate:
		result.attacker_hits.append(true)
		var damage = stats.damage
		
		print("  Crit roll: %d vs %d%% crit rate" % [crit_roll, stats.crit_rate])
		if crit_roll < stats.crit_rate:
			result.attacker_crits.append(true)
			damage *= 3  # Critical hit multiplier
			print("  Ã°Å¸â€™Â¥ CRITICAL HIT! %d damage!" % damage)
		else:
			result.attacker_crits.append(false)
			print("  Ã°Å¸Å½Â¯ Hit for %d damage!" % damage)
		
		result.total_damage_to_defender += damage
	else:
		result.attacker_hits.append(false)
		result.attacker_crits.append(false)
		print("  Ã°Å¸â€™Â¨ Attack missed!")
	
	# Counter attack check - FIXED LOGIC
	if stats.can_counter and result.total_damage_to_defender < 100:  # Defender still alive
		var defender_hp_after_first = combat_defender.hp - result.total_damage_to_defender
		print("\nÃ°Å¸â€â€ž Checking counter attack:")
		print("  Defender HP after first attack: %d" % defender_hp_after_first)
		print("  Can counter: %s" % stats.can_counter)
		
		if defender_hp_after_first > 0:
			print("  Ã°Å¸â€”Â¡Ã¯Â¸Â Counter attack!")
			
			# Calculate counter attack stats
			var counter_stats = calculate_counter_stats(combat_defender, combat_attacker)
			print("  Counter stats: ", counter_stats)
			
			var counter_hit_roll = randi() % 100
			var counter_crit_roll = randi() % 100
			
			print("  Counter hit roll: %d vs %d%%" % [counter_hit_roll, counter_stats.hit_rate])
			
			if counter_hit_roll < counter_stats.hit_rate:
				result.defender_hits.append(true)
				result.defender_countered = true
				var counter_damage = counter_stats.damage
				
				print("  Counter crit roll: %d vs %d%%" % [counter_crit_roll, counter_stats.crit_rate])
				if counter_crit_roll < counter_stats.crit_rate:
					result.defender_crits.append(true)
					counter_damage *= 3
					print("  Ã°Å¸â€™Â¥ COUNTER CRITICAL! %d damage!" % counter_damage)
				else:
					result.defender_crits.append(false)
					print("  Ã°Å¸Å½Â¯ Counter hits for %d damage!" % counter_damage)
				
				result.total_damage_to_attacker += counter_damage
			else:
				result.defender_hits.append(false)
				result.defender_crits.append(false)
				print("  Ã°Å¸â€™Â¨ Counter attack missed!")
	else:
		print("\nÃ¢ÂÅ’ No counter attack (can't counter or defender defeated)")
	
	# Double attack check - only if attacker is still alive after counter
	if stats.can_double and result.attacker_hits[0]:
		var attacker_hp_after_counter = combat_attacker.hp - result.total_damage_to_attacker
		print("\nÃ¢Å¡Â¡ Checking double attack:")
		print("  Attacker HP after counter: %d" % attacker_hp_after_counter)
		
		if attacker_hp_after_counter > 0:
			var defender_hp_for_double = combat_defender.hp - result.total_damage_to_defender
			if defender_hp_for_double > 0:
				print("  Ã°Å¸â€”Â¡Ã¯Â¸Â Double attack!")
				var double_hit_roll = randi() % 100
				var double_crit_roll = randi() % 100
				
				print("  Double hit roll: %d vs %d%%" % [double_hit_roll, stats.hit_rate])
				
				if double_hit_roll < stats.hit_rate:
					result.attacker_hits.append(true)
					var damage = stats.damage
					
					print("  Double crit roll: %d vs %d%%" % [double_crit_roll, stats.crit_rate])
					if double_crit_roll < stats.crit_rate:
						result.attacker_crits.append(true)
						damage *= 3
						print("  Ã°Å¸â€™Â¥ DOUBLE CRITICAL! %d damage!" % damage)
					else:
						result.attacker_crits.append(false)
						print("  Ã°Å¸Å½Â¯ Double attack hits for %d damage!" % damage)
					
					result.total_damage_to_defender += damage
				else:
					result.attacker_hits.append(false)
					result.attacker_crits.append(false)
					print("  Ã°Å¸â€™Â¨ Double attack missed!")
			else:
				print("  Ã¢ÂÅ’ Defender already defeated, no double attack")
		else:
			print("  Ã¢ÂÅ’ Attacker defeated by counter, no double attack")
	
	print("=== COMBAT RESOLUTION COMPLETE ===\n")
	return result

func _on_unit_finished_move(unit: Unit):
	var grid_pos: Vector2i = gridmap.local_to_map(unit.global_position)
	var terrain_info: Dictionary = terrain_manager.get_terrain_info(grid_pos)

	if terrain_info:
		unit.apply_terrain_effects(terrain_info)
	else:
		# Reset ke stat dasar kalau tidak ada efek terrain
		unit.apply_terrain_effects({})

func calculate_counter_stats(defender: Node, attacker: Node) -> Dictionary:
	"""Calculate counter attack statistics"""
	var defender_weapon = defender.get_equipped_weapon()
	if not defender_weapon:
		return {"damage": 0, "hit_rate": 0, "crit_rate": 0}
	
	# Get weapon stats
	var weapon_might = defender_weapon.power if "power" in defender_weapon else 0
	var weapon_accuracy = defender_weapon.accuracy if "accuracy" in defender_weapon else 100
	var is_magic_weapon = defender_weapon.is_magic if "is_magic" in defender_weapon else false
	
	# Get defender stats (now acting as attacker)
	var att_str = defender.str if "str" in defender else 0
	var att_mag = defender.mag if "mag" in defender else 0
	var att_skl = defender.skl if "skl" in defender else 0
	var att_lck = defender.lck if "lck" in defender else 0
	
	# Get attacker stats (now acting as defender)
	var def_def = attacker.def if "def" in attacker else 0
	var def_res = attacker.res if "res" in attacker else 0
	var def_spd = attacker.spd if "spd" in attacker else 0
	var def_lck = attacker.lck if "lck" in attacker else 0
	
	# Calculate counter attack power
	var attack_stat = att_mag if is_magic_weapon else att_str
	var attack_power = weapon_might + attack_stat
	
	# Calculate defense
	var defense_stat = def_res if is_magic_weapon else def_def
	defense_stat += attacker.defend_bonus if "defend_bonus" in attacker else 0
	
	# Calculate damage
	var damage = max(attack_power - defense_stat, 0)
	
	# Calculate hit rate
	var base_hit = weapon_accuracy + (att_skl * 2) + (att_lck / 2)
	var avoid = (def_spd * 2) + (def_lck / 2)
	var hit_rate = clamp(base_hit - avoid, 0, 100)
	
	# Calculate critical rate
	var crit_rate = max((att_skl / 2) + (att_lck / 4) - (def_lck / 2), 0)
	
	return {
		"damage": damage,
		"hit_rate": hit_rate,
		"crit_rate": crit_rate,
		"weapon_name": defender_weapon.name if "name" in defender_weapon else "Unknown"
	}

func calculate_combat_stats(attacker: Node, defender: Node, weapon: Resource) -> Dictionary:
	"""Calculate complete Fire Emblem combat statistics - FIXED"""
	var stats = {}
	
	# Get weapon stats
	var weapon_might = weapon.power if "power" in weapon else 0
	var weapon_accuracy = weapon.accuracy if "accuracy" in weapon else 100
	var weapon_type = weapon.weapon_type if "weapon_type" in weapon else "Sword"
	var weapon_range = weapon.range if "range" in weapon else 1
	var is_magic_weapon = weapon.is_magic if "is_magic" in weapon else false
	
	# Get attacker stats
	var att_str = attacker.str if "str" in attacker else 0
	var att_mag = attacker.mag if "mag" in attacker else 0
	var att_skl = attacker.skl if "skl" in attacker else 0
	var att_spd = attacker.spd if "spd" in attacker else 0
	var att_lck = attacker.lck if "lck" in attacker else 0
	
	# Get defender stats
	var def_def = defender.def if "def" in defender else 0
	var def_res = defender.res if "res" in defender else 0
	var def_spd = defender.spd if "spd" in defender else 0
	var def_lck = defender.lck if "lck" in defender else 0
	
	# Get defender weapon for counter attack
	var defender_weapon = defender.get_equipped_weapon()
	var defender_weapon_type = "None"
	if defender_weapon and "weapon_type" in defender_weapon:
		defender_weapon_type = defender_weapon.weapon_type
	
	# Calculate attack power
	var attack_stat = att_mag if is_magic_weapon else att_str
	var attack_power = weapon_might + attack_stat
	
	# Calculate defense (include defend bonus)
	var defense_stat = def_res if is_magic_weapon else def_def
	defense_stat += defender.defend_bonus if "defend_bonus" in defender else 0
	
	# Calculate damage
	var damage = max(attack_power - defense_stat, 0)
	
	# Calculate hit rate
	var base_hit = weapon_accuracy + (att_skl * 2) + (att_lck / 2)
	var avoid = (def_spd * 2) + (def_lck / 2)
	var hit_rate = clamp(base_hit - avoid, 0, 100)
	
	# Calculate critical rate
	var crit_rate = max((att_skl / 2) + (att_lck / 4) - (def_lck / 2), 0)
	
	# Apply weapon triangle bonus/penalty
	var triangle_bonus = get_weapon_triangle_bonus(weapon_type, defender_weapon_type)
	hit_rate += triangle_bonus
	damage = max(damage + (triangle_bonus / 5), 0)
	
	# Double attack check
	var can_double = (att_spd - def_spd) >= 4
	
	# FIXED: Counter attack check with proper range logic
	var can_counter = false
	if defender_weapon:
		# Get both units' grid positions
		var attacker_grid = attacker.grid_position if "grid_position" in attacker else Vector2i(0, 0)
		var defender_grid = defender.grid_position if "grid_position" in defender else Vector2i(0, 0)
		
		# Calculate actual distance between units
		var distance = abs(attacker_grid.x - defender_grid.x) + abs(attacker_grid.y - defender_grid.y)
		
		# Get defender weapon range
		var defender_range = 1
		if "range" in defender_weapon:
			defender_range = defender_weapon.range
		
		# Can counter if defender's weapon can reach the attacker
		can_counter = distance <= defender_range
		
		print("Ã°Å¸â€Â Counter check: Distance=%d, Defender weapon range=%d, Can counter=%s" % [distance, defender_range, can_counter])
	
	stats = {
		"attacker_name": attacker.unit_name if "unit_name" in attacker else attacker.name,
		"defender_name": defender.unit_name if "unit_name" in defender else defender.name,
		"weapon_name": weapon.name if "name" in weapon else "Unknown",
		"weapon_type": weapon_type,
		"defender_weapon_type": defender_weapon_type,
		"attack_power": attack_power,
		"damage": damage,
		"hit_rate": hit_rate,
		"crit_rate": crit_rate,
		"can_double": can_double,
		"can_counter": can_counter,
		"triangle_bonus": triangle_bonus,
		"is_magic": is_magic_weapon,
		"distance": abs(attacker.grid_position.x - defender.grid_position.x) + abs(attacker.grid_position.y - defender.grid_position.y) if "grid_position" in attacker and "grid_position" in defender else 1
	}
	
	return stats

# Add these fixes to your GameScene.gd

# Replace your existing apply_combat_results_with_counter function
func apply_combat_results_with_counter(attacker: Node, defender: Node, result: Dictionary):
	"""Apply combat results with proper visual feedback - FIXED"""
	print("\nÃ°Å¸Â©Â¸ === APPLYING COMBAT RESULTS ===")
	
	# Apply damage to defender first
	if result.total_damage_to_defender > 0:
		print("Ã°Å¸â€™â€ %s takes %d damage!" % [
			defender.unit_name if "unit_name" in defender else defender.name,
			result.total_damage_to_defender
		])
		
		# Apply damage
		if defender.has_method("take_damage"):
			defender.take_damage(result.total_damage_to_defender)
		elif "hp" in defender:
			defender.hp = max(defender.hp - result.total_damage_to_defender, 0)
		
		# Play hurt animation with GUARANTEED reset
		await play_hurt_animation_guaranteed_reset(defender)
	
	# Apply counter damage to attacker if there was a counter
	if result.total_damage_to_attacker > 0:
		print("Ã°Å¸â€â€ž %s counters for %d damage!" % [
			defender.unit_name if "unit_name" in defender else defender.name,
			result.total_damage_to_attacker
		])
		
		# Apply counter damage
		if attacker.has_method("take_damage"):
			attacker.take_damage(result.total_damage_to_attacker)
		elif "hp" in attacker:
			attacker.hp = max(attacker.hp - result.total_damage_to_attacker, 0)
		
		# Play hurt animation for attacker with GUARANTEED reset
		await play_hurt_animation_guaranteed_reset(attacker)
	
	# Show remaining HP
	if "hp" in defender:
		print("Ã¢ÂÂ¤Ã¯Â¸Â %s HP: %d/%d" % [
			defender.unit_name if "unit_name" in defender else defender.name,
			defender.hp,
			defender.max_hp if "max_hp" in defender else defender.hp
		])
	
	if "hp" in attacker:
		print("Ã¢ÂÂ¤Ã¯Â¸Â %s HP: %d/%d" % [
			attacker.unit_name if "unit_name" in attacker else attacker.name,
			attacker.hp,
			attacker.max_hp if "max_hp" in attacker else attacker.hp
		])
	
	print("=== COMBAT RESULTS APPLIED ===\n")

# NEW FUNCTION: Guaranteed hurt animation reset
func play_hurt_animation_guaranteed_reset(unit: Node):
	"""Play hurt animation with 100% guaranteed color reset"""
	if not unit or not unit.sprite:
		return
	
	print("Ã°Å¸Å½Â­ Playing GUARANTEED hurt animation for: %s" % unit.name)
	
	# Store original color (always white for units)
	var original_modulate = Color.WHITE
	print("  Target restore color: %s" % original_modulate)
	
	# Play hurt animation if available
	if unit.has_method("play_hurt"):
		unit.play_hurt()
	
	# Flash red effect
	unit.sprite.modulate = Color.RED
	print("  Applied red tint")
	
	# Wait for hurt animation/flash - shorter duration
	await get_tree().create_timer(0.2).timeout
	
	# GUARANTEED restore - multiple attempts
	for i in range(3):
		unit.sprite.modulate = original_modulate
		await get_tree().create_timer(0.05).timeout
		print("  Restore attempt %d: %s" % [i+1, unit.sprite.modulate])
	
	# Force idle animation
	if unit.has_method("play_idle"):
		unit.play_idle()
		print("  Forced idle animation")
	
	# Final guarantee check
	await get_tree().create_timer(0.1).timeout
	if unit and unit.sprite:
		unit.sprite.modulate = Color.WHITE
		print("  Final guarantee: Color set to WHITE")
		
		# Emergency reset if still stuck
		if unit.sprite.modulate != Color.WHITE:
			unit.sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)  # Explicit white
			print("  Emergency reset applied!")

# Add this function to fix stuck red units immediately
func emergency_fix_all_unit_colors():
	"""Emergency function to fix all units stuck with red color"""
	print("Ã°Å¸Å¡Â¨ EMERGENCY: Fixing all unit colors")
	
	var all_units = get_all_units()
	for unit in all_units:
		if unit and unit.sprite:
			var old_color = unit.sprite.modulate
			unit.sprite.modulate = Color.WHITE
			
			# Force idle animation
			if unit.has_method("play_idle"):
				unit.play_idle()
			
			print("  Fixed %s: %s -> WHITE" % [unit.name, old_color])
	
	print("Ã¢Å“â€¦ Emergency fix complete!")

# Add this to your execute_attack function - replace the existing one
func execute_attack(attacker: Node, defender: Node, weapon: Resource):
	"""Execute complete Fire Emblem style attack with GUARANTEED color reset"""
	print("\nÃ¢Å¡â€Ã¯Â¸Â === EXECUTING ATTACK ===")
	print("Attacker: ", attacker.unit_name if "unit_name" in attacker else attacker.name)
	print("Defender: ", defender.unit_name if "unit_name" in defender else defender.name)
	print("Weapon: ", weapon.name if "name" in weapon else "Unknown")
	
	is_combat_active = true
	combat_attacker = attacker
	combat_defender = defender

	# Equip the selected weapon
	if attacker.has_method("equip_weapon_by_instance"):
		attacker.equip_weapon_by_instance(weapon)
	
	# Play attack animation
	if attacker.has_method("play_attack"):
		attacker.play_attack()
	
	# Calculate combat stats
	var combat_stats = calculate_combat_stats(attacker, defender, weapon)
	print("Combat Stats: ", combat_stats)
	
	# Display combat preview
	show_combat_preview(combat_stats)
	
	# Wait a bit for animation
	await get_tree().create_timer(0.3).timeout
	
	# Execute the actual combat with guaranteed reset
	var combat_result = resolve_combat_with_counter(combat_stats)
	print("Combat Result: ", combat_result)
	
	# Apply damage and effects with GUARANTEED color reset
	await apply_combat_results_with_counter(attacker, defender, combat_result)
	
	# CRITICAL: Force both units back to normal state
	await force_units_to_normal_state(attacker, defender)
	
	# Check if any unit is defeated
	if defender.has_method("is_dead") and defender.is_dead():
		handle_unit_death(defender)
	elif "hp" in defender and defender.hp <= 0:
		handle_unit_death(defender)
	
	if attacker.has_method("is_dead") and attacker.is_dead():
		handle_unit_death(attacker)
	elif "hp" in attacker and attacker.hp <= 0:
		handle_unit_death(attacker)
	
	is_combat_active = false
	combat_attacker = null
	combat_defender = null
	
	print("Ã¢Å“â€¦ Attack complete - units ready for next combat")
	print("=== ATTACK COMPLETE ===\n")

# NEW FUNCTION: Force units to normal state
func force_units_to_normal_state(attacker: Node, defender: Node):
	"""Force both units back to completely normal state"""
	print("Ã°Å¸â€Â§ Forcing units to normal state...")
	
	var units_to_fix = [attacker, defender]
	
	for unit in units_to_fix:
		if not unit or not unit.sprite:
			continue
			
		print("  Fixing unit: %s" % unit.name)
		
		# Stop all animations
		if unit.sprite.is_playing():
			unit.sprite.stop()
		
		# Force white color with multiple methods
		unit.sprite.modulate = Color.WHITE
		unit.sprite.self_modulate = Color.WHITE
		unit.sprite.material = null  # Clear any material effects
		
		# Force idle animation
		if unit.has_method("play_idle"):
			unit.play_idle()
		elif unit.sprite.sprite_frames and unit.sprite.sprite_frames.has_animation("Idle"):
			unit.sprite.play("Idle")
		
		# Clear any stuck timers
		if unit.has_node("HurtColorTimer"):
			unit.get_node("HurtColorTimer").stop()
		
		print("    Color: %s" % unit.sprite.modulate)
		print("    Animation: %s" % unit.sprite.animation)
		print("    Ã¢Å“â€¦ Fixed!")
	
	print("Ã°Å¸â€Â§ All units forced to normal state!")

# Add this function to be called from the Godot console for debugging
func console_fix_colors():
	"""Console command to fix stuck red colors"""
	emergency_fix_all_unit_colors()

# Add this function to reset combat state completely
func reset_combat_state():
	"""Reset all combat-related states"""
	print("Ã°Å¸â€â€ž Resetting combat state...")
	
	is_combat_active = false
	combat_attacker = null
	combat_defender = null
	is_action_mode = false
	current_action = ""
	selected_unit = null
	attack_target_unit = null
	selected_weapon = null
	
	# Clear all range tiles
	clear_range_tiles()
	
	# Hide all UI
	if action_menu:
		action_menu.hide()
	if weapon_select_menu:
		weapon_select_menu.hide()
	if item_select_menu:
		item_select_menu.hide()
	
	# Fix all unit colors
	emergency_fix_all_unit_colors()
	
	print("Ã¢Å“â€¦ Combat state reset complete!")

# Add this to your _ready() function
func setup_emergency_keybinds():
	"""Setup emergency key bindings for fixing stuck states"""
	# You can call these functions from the debugger console:
	# - console_fix_colors()
	# - reset_combat_state()
	# - emergency_fix_all_unit_colors()
	pass

func play_hurt_animation_safe(unit: Node):
	"""Play hurt animation with guaranteed reset to normal color"""
	if not unit or not unit.sprite:
		return
	
	print("Ã°Å¸Å½Â­ Playing safe hurt animation for: %s" % unit.name)
	
	# Store original color
	var original_modulate = unit.sprite.modulate
	print("  Original color: %s" % original_modulate)
	
	# Play hurt animation if available
	if unit.has_method("play_hurt"):
		unit.play_hurt()
	
	# Flash red effect
	unit.sprite.modulate = Color.RED
	print("  Applied red tint")
	
	# Wait for hurt animation/flash
	await get_tree().create_timer(0.3).timeout
	
	# CRITICAL: Always restore original color
	unit.sprite.modulate = original_modulate
	print("  Restored original color: %s" % original_modulate)
	
	# Ensure idle animation
	if unit.has_method("play_idle"):
		unit.play_idle()
	
	# Double-check color restoration after a brief delay
	await get_tree().create_timer(0.1).timeout
	if unit and unit.sprite:
		unit.sprite.modulate = Color.WHITE  # Force to white as failsafe
		print("  Failsafe: Restored to white")

func get_weapon_triangle_bonus(attacker_type: String, defender_type: String) -> int:
	"""Fire Emblem weapon triangle system"""
	var triangle_advantage = {
		"Sword": "Axe",
		"Axe": "Lance", 
		"Lance": "Sword",
		"Sorcery": "Miracle",
		"Miracle": "BlackMagic",
		"BlackMagic": "Sorcery"
	}
	
	var triangle_disadvantage = {
		"Axe": "Sword",
		"Lance": "Axe",
		"Sword": "Lance",
		"Miracle": "Sorcery",
		"BlackMagic": "Miracle",
		"Sorcery": "BlackMagic"
	}
	
	if triangle_advantage.has(attacker_type) and triangle_advantage[attacker_type] == defender_type:
		print("Ã°Å¸Å¸Â¢ Weapon Triangle Advantage: +15 Hit, +1 Damage")
		return 15  # Advantage
	elif triangle_disadvantage.has(attacker_type) and triangle_disadvantage[attacker_type] == defender_type:
		print("Ã°Å¸â€Â´ Weapon Triangle Disadvantage: -15 Hit, -1 Damage")
		return -15  # Disadvantage
	else:
		print("Ã¢Å¡Âª Weapon Triangle Neutral")
		return 0  # Neutral

func show_combat_preview(stats: Dictionary):
	"""Show combat preview UI (implement based on your UI system)"""
	print("\nÃ°Å¸â€œÅ  === COMBAT PREVIEW ===")
	print("%s attacks %s" % [stats.attacker_name, stats.defender_name])
	print("Weapon: %s vs %s" % [stats.weapon_name, stats.defender_weapon_type])
	print("Damage: %d" % stats.damage)
	print("Hit Rate: %d%%" % stats.hit_rate)
	print("Critical: %d%%" % stats.crit_rate)
	print("Double Attack: %s" % ("Yes" if stats.can_double else "No"))
	print("Counter Attack: %s" % ("Yes" if stats.can_counter else "No"))
	if stats.triangle_bonus != 0:
		var bonus_text = "Advantage" if stats.triangle_bonus > 0 else "Disadvantage"
		print("Weapon Triangle: %s (%+d)" % [bonus_text, stats.triangle_bonus])
	print("=========================\n")

func resolve_combat(stats: Dictionary) -> Dictionary:
	"""Resolve the actual combat with RNG"""
	var result = {
		"attacker_hits": [],
		"defender_hits": [],
		"attacker_crits": [],
		"defender_crits": [],
		"total_damage_to_defender": 0,
		"total_damage_to_attacker": 0
	}
	
	# Attacker's first attack
	var hit_roll = randi() % 100
	var crit_roll = randi() % 100
	
	if hit_roll < stats.hit_rate:
		result.attacker_hits.append(true)
		var damage = stats.damage
		
		if crit_roll < stats.crit_rate:
			result.attacker_crits.append(true)
			damage *= 3  # Critical hit multiplier
			print("Ã°Å¸â€™Â¥ CRITICAL HIT!")
		else:
			result.attacker_crits.append(false)
		
		result.total_damage_to_defender += damage
		print("Ã°Å¸Å½Â¯ Attack hits for %d damage!" % damage)
	else:
		result.attacker_hits.append(false)
		result.attacker_crits.append(false)
		print("Ã°Å¸â€™Â¨ Attack misses!")
	
	# Counter attack (if applicable)
	if stats.can_counter and result.total_damage_to_defender < 100:  # Defender still alive
		print("Ã°Å¸â€â€ž Counter attack!")
		# Calculate counter attack damage (simplified)
		var counter_damage = calculate_counter_damage(combat_defender, combat_attacker)
		var counter_hit_roll = randi() % 100
		var counter_hit_rate = 80  # Simplified counter hit rate
		
		if counter_hit_roll < counter_hit_rate:
			result.defender_hits.append(true)
			result.total_damage_to_attacker += counter_damage
			print("Ã°Å¸Å½Â¯ Counter attack hits for %d damage!" % counter_damage)
		else:
			result.defender_hits.append(false)
			print("Ã°Å¸â€™Â¨ Counter attack misses!")
	
	# Double attack (if applicable and first attack hit)
	if stats.can_double and result.attacker_hits[0] and result.total_damage_to_defender < 100:
		print("Ã¢Å¡Â¡ Double attack!")
		var double_hit_roll = randi() % 100
		var double_crit_roll = randi() % 100
		
		if double_hit_roll < stats.hit_rate:
			result.attacker_hits.append(true)
			var damage = stats.damage
			
			if double_crit_roll < stats.crit_rate:
				result.attacker_crits.append(true)
				damage *= 3
				print("Ã°Å¸â€™Â¥ DOUBLE CRITICAL HIT!")
			else:
				result.attacker_crits.append(false)
			
			result.total_damage_to_defender += damage
			print("Ã°Å¸Å½Â¯ Double attack hits for %d damage!" % damage)
		else:
			result.attacker_hits.append(false)
			result.attacker_crits.append(false)
			print("Ã°Å¸â€™Â¨ Double attack misses!")
	
	return result

func calculate_counter_damage(defender: Node, attacker: Node) -> int:
	"""Calculate counter attack damage"""
	if not ("equipped_weapon" in defender) or not defender.equipped_weapon:
		return 0
	
	var weapon = defender.equipped_weapon
	var weapon_might = weapon.power if "power" in weapon else 0
	var is_magic = weapon.is_magic if "is_magic" in weapon else false
	
	var att_stat = defender.mag if is_magic else defender.str
	var def_stat = attacker.res if is_magic else attacker.def
	
	var damage = max((weapon_might + att_stat) - def_stat, 0)
	return damage

func apply_combat_results(attacker: Node, defender: Node, result: Dictionary):
	"""Apply the results of combat to both units"""
	print("\nÃ°Å¸Â©Â¸ === APPLYING COMBAT RESULTS ===")
	
	# Apply damage to defender
	if result.total_damage_to_defender > 0:
		if defender.has_method("take_damage"):
			defender.take_damage(result.total_damage_to_defender)
		elif "hp" in defender:
			defender.hp = max(defender.hp - result.total_damage_to_defender, 0)
		
		print("Ã°Å¸â€™â€ %s takes %d damage!" % [
			defender.unit_name if "unit_name" in defender else defender.name,
			result.total_damage_to_defender
		])
		
		# Play hurt animation if available
		if defender.has_method("play_hurt"):
			defender.play_hurt()
	
	# Apply damage to attacker (from counter attack)
	if result.total_damage_to_attacker > 0:
		if attacker.has_method("take_damage"):
			attacker.take_damage(result.total_damage_to_attacker)
		elif "hp" in attacker:
			attacker.hp = max(attacker.hp - result.total_damage_to_attacker, 0)
		
		print("Ã°Å¸â€™â€ %s takes %d counter damage!" % [
			attacker.unit_name if "unit_name" in attacker else attacker.name,
			result.total_damage_to_attacker
		])
		
		if attacker.has_method("play_hurt"):
			attacker.play_hurt()
	
	# Show remaining HP
	if "hp" in defender:
		print("Ã¢ÂÂ¤Ã¯Â¸Â %s HP: %d/%d" % [
			defender.unit_name if "unit_name" in defender else defender.name,
			defender.hp,
			defender.max_hp if "max_hp" in defender else defender.hp
		])
	
	if "hp" in attacker:
		print("Ã¢ÂÂ¤Ã¯Â¸Â %s HP: %d/%d" % [
			attacker.unit_name if "unit_name" in attacker else attacker.name,
			attacker.hp,
			attacker.max_hp if "max_hp" in attacker else attacker.hp
		])
	
	print("=== COMBAT RESULTS APPLIED ===\n")

func handle_unit_death(unit: Node):
	"""Handle when a unit is defeated"""
	print("Ã¢Ëœ Ã¯Â¸Â %s has been defeated!" % (unit.unit_name if "unit_name" in unit else unit.name))
	
	# Play death animation if available
	if unit.has_method("play_death"):
		unit.play_death()
		await get_tree().create_timer(1.0).timeout
	
	# Remove from unit arrays
	if unit in player_units:
		player_units.erase(unit)
	if unit in enemy_units:
		enemy_units.erase(unit)
	
	# Remove from groups
	if unit.is_in_group("Players"):
		unit.remove_from_group("Players")
	if unit.is_in_group("Enemies"):
		unit.remove_from_group("Enemies")
	
	# Remove from scene
	unit.queue_free()
	
	# Check win/lose conditions
	check_battle_end_conditions()
	
func remove_unit(unit):
	units_node.remove_child(unit)
	if unit in player_units:
		player_units.erase(unit)
	elif unit in enemy_units:
		enemy_units.erase(unit)
	unit.queue_free()

func check_battle_end_conditions():
	"""Check if battle should end"""
	if player_units.size() == 0:
		print("Ã°Å¸â€™â‚¬ Thy Fellowship Undone! Felled!")
		# Handle game over
	elif enemy_units.size() == 0:
		print("Ã°Å¸Å½â€° All Foes Vanquished! Glory Achieved!")
		# Handle victory

# === DEBUG AND UTILITY FUNCTIONS ===

func debug_current_setup():
	print("\nÃ°Å¸â€Â === CURRENT SETUP DEBUG ===")
	print("Scene tree structure:")
	print("- GameScene")
	print("  - Gridmap: ", gridmap != null)
	print("  - Units: ", units_node != null)
	print("  - MoveRangeTiles: ", move_range_tiles != null)
	print("  - AttackRangeTiles: ", attack_range_tiles != null)
	
	if gridmap:
		print("Main Gridmap details:")
		print("  - Position: ", gridmap.position)
		print("  - Scale: ", gridmap.scale)
		print("  - TileSet assigned: ", gridmap.tile_set != null)
		if gridmap.tile_set:
			print("  - Tile size: ", gridmap.tile_set.tile_size)
	
	if move_range_tiles:
		print("MoveRangeTiles details:")
		print("  - Position: ", move_range_tiles.position)
		print("  - Scale: ", move_range_tiles.scale)
		print("  - TileSet assigned: ", move_range_tiles.tile_set != null)
		if move_range_tiles.tile_set:
			print("  - Tile size: ", move_range_tiles.tile_set.tile_size)
	
	print("TILE_SIZE variable: ", TILE_SIZE)
	print("Unit arrays:")
	print("  - Player unit scenes: ", player_unit_scenes.size())
	print("  - Enemy unit scenes: ", enemy_unit_scenes.size())
	print("  - Player spawn positions: ", player_spawn_positions.size())
	print("  - Enemy spawn positions: ", enemy_spawn_positions.size())
	print("=== SETUP DEBUG COMPLETE ===\n")

# === CONSOLE CALLABLE FUNCTIONS ===

func console_fix():
	"""Quick console fix - call this from debugger"""
	fix_all_unit_positions_immediately()

func console_list():
	"""List all units from console"""
	list_all_units()

func list_all_units():
	"""Debug function to list all units and their positions"""
	print("\nÃ°Å¸â€˜Â¥ === ALL UNITS LIST ===")
	
	var all_units = []
	if units_node:
		all_units.append_array(units_node.get_children())
	all_units.append_array(player_units)
	all_units.append_array(enemy_units)
	
	var unique_units = []
	for unit in all_units:
		if not unique_units.has(unit):
			unique_units.append(unit)
	
	for i in range(unique_units.size()):
		var unit = unique_units[i]
		print("Unit ", i, ":")
		print("  - Name: ", unit.name)
		print("  - Position: ", unit.position)
		if "grid_position" in unit:
			print("  - Grid: ", unit.grid_position)
		if "tile_pos" in unit:
			print("  - Tile pos: ", unit.tile_pos)
		if "is_player_controlled" in unit:
			print("  - Player controlled: ", unit.is_player_controlled)
		
		var mapped_grid = world_to_grid_position_perfect(unit.position)
		print("  - Position maps to grid: ", mapped_grid)
	print("=== UNITS LIST COMPLETE ===\n")

# === TESTING FUNCTIONS ===

func test_combat():
	"""Test combat system with current units"""
	if player_units.size() > 0 and enemy_units.size() > 0:
		var attacker = player_units[0]
		var defender = enemy_units[0]
		if attacker.weapon_list.size() > 0:
			var weapon = attacker.weapon_list[0]
			print("Ã°Å¸Â§Âª Testing combat between ", attacker.name, " and ", defender.name)
			execute_attack(attacker, defender, weapon)
		else:
			print("Ã¢ÂÅ’ Attacker has no weapons!")
	else:
		print("Ã¢ÂÅ’ Need at least one player and one enemy unit to test combat!")

func get_all_units() -> Array:
	"""Get all units currently in the scene"""
	var all_units = []
	if units_node:
		all_units.append_array(units_node.get_children())
	return all_units

func get_player_units() -> Array:
	"""Get all player-controlled units"""
	return player_units.duplicate()

func get_enemy_units() -> Array:
	"""Get all enemy units"""
	return enemy_units.duplicate()

func get_unit_at_position(grid_pos: Vector2i):
	"""Get the unit at a specific grid position"""
	return _get_unit_on_tile(grid_pos)

func get_triangle_advantage(attacker_type: String, defender_type: String) -> float:
	var triangle = {
		"Sword": "Axe",
		"Axe": "Lance",
		"Lance": "Sword",
		"Sorcery": "Miracle",
		"Miracle": "Black",
		"Black": "Sorcery"
	}
	if triangle.get(attacker_type, "") == defender_type:
		return 1.2
	elif triangle.get(defender_type, "") == attacker_type:
		return 0.8
	return 1.0

func execute_combat(attacker, defender):
	var atk_weapon = attacker.equipped_weapon
	var def_weapon = defender.equipped_weapon
	
	if atk_weapon == null:
		return
	
	var atk_type = atk_weapon.weapon_type
	var def_type = def_weapon.weapon_type if def_weapon != null else ""
	var advantage = get_triangle_advantage(atk_type, def_type)

	var base_attack = attacker.str if atk_weapon.is_physical else attacker.mag
	var base_defense = defender.def if atk_weapon.is_physical else defender.res
	var damage = int(base_attack * advantage) - base_defense
	damage = max(damage, 0)

	defender.hp -= damage
	print("%s attacked %s for %d damage" % [attacker.unit_name, defender.unit_name, damage])
	
	if defender.hp > 0:
		defender.blink_red()
	else:
		remove_unit(defender)

	# Ã°Å¸â€Â§ FIXED: Counter Attack using single 'range' property
	if defender.hp > 0 and def_weapon != null:
		var distance = attacker.grid_position.distance_to(defender.grid_position)
		var def_range = def_weapon.range if "range" in def_weapon else 1
		
		if distance <= def_range:
			var counter_adv = get_triangle_advantage(def_type, atk_type)
			var counter_dmg = int((defender.str if def_weapon.is_physical else defender.mag) * counter_adv)
			counter_dmg -= (attacker.def if def_weapon.is_physical else attacker.res)
			counter_dmg = max(counter_dmg, 0)
			
			attacker.hp -= counter_dmg
			print("%s countered %s for %d damage" % [defender.unit_name, attacker.unit_name, counter_dmg])
			
			if attacker.hp > 0:
				attacker.blink_red()
			else:
				remove_unit(attacker)

# Di dalam GameScene.gd
# Di dalam GameScene.gd

func _unhandled_input(event):
	# === LOGIKA UNTUK KLIK KIRI ===
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		# PENJAGA UTAMA: Jangan proses klik jika ada animasi atau menu lain aktif.
		if is_animating or action_menu.visible or weapon_select_menu.visible or item_select_menu.visible:
			return

		var mouse_pos = get_global_mouse_position()
		var tile_under_mouse = gridmap.local_to_map(mouse_pos)
		var clicked_unit = _get_unit_under_mouse()
		
		# BAGIAN 1: MENANGANI AKSI (JIKA UNIT SUDAH DIPILIH)
		if selected_unit:
			if current_action == "Move":
				if move_range_tiles.get_cell_source_id(0, tile_under_mouse) != -1:
					clear_range_tiles()
					await move_unit_to_tile_perfect(selected_unit, tile_under_mouse)
				else:
					deselect_unit()
				return
			
			elif current_action == "Attack":
				if potential_target:
					battle_forecast_ui.hide_forecast()
					await execute_battle_and_cleanup(selected_unit, potential_target, selected_unit.equipped_weapon)
				else:
					deselect_unit()
				return
		
		# BAGIAN 2: MENANGANI PEMILIHAN UNIT (JIKA TIDAK ADA UNIT YANG DIPILIH)
		else:
			if clicked_unit and clicked_unit.is_player_controlled and not clicked_unit.has_acted:
				select_unit(clicked_unit)
			else:
				# Jika tidak ada unit yang diklik, klik kiri tidak melakukan apa-apa.
				# Panel info terrain akan ditampilkan dengan spasi.
				pass

	# === LOGIKA UNTUK KLIK KANAN ===
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.is_pressed():
		terrain_info_panel.hide_terrain_info()
		_handle_right_click()

	# === LOGIKA BARU DENGAN TOMBOL SHIFT KIRI ===
	if event is InputEventKey and event.pressed and event.keycode == KEY_SHIFT:
		# Menampilkan atau menyembunyikan panel dengan tombol shift kiri
		if terrain_info_panel.is_visible():
			terrain_info_panel.hide_terrain_info()
		else:
			var mouse_pos = get_global_mouse_position()
			var tile_under_mouse = gridmap.local_to_map(mouse_pos)
			var map_rect = Rect2i(gridmap.get_used_rect().position, gridmap.get_used_rect().size)
			if map_rect.has_point(tile_under_mouse):
				var terrain_info = terrain_manager.get_terrain_info(tile_under_mouse)
				if not terrain_info.is_empty():
					terrain_info_panel.show_terrain_info(terrain_info, mouse_pos)
				else:
					terrain_info_panel.hide_terrain_info()
			else:
				terrain_info_panel.hide_terrain_info()

func _handle_terrain_info_click(mouse_pos: Vector2):
	var tile_under_mouse = gridmap.local_to_map(mouse_pos)
	
	# Cek apakah mouse berada dalam batas peta
	var map_rect = Rect2i(gridmap.get_used_rect().position, gridmap.get_used_rect().size)
	if map_rect.has_point(tile_under_mouse):
		var terrain_info = terrain_manager.get_terrain_info(tile_under_mouse)
		
		if not terrain_info.is_empty():
			terrain_info_panel.show_terrain_info(terrain_info, mouse_pos)
		else:
			terrain_info_panel.hide_terrain_info()
	else:
		terrain_info_panel.hide_terrain_info()

func _hide_all_panels():
	action_menu.hide_menu()
	unit_status_panel.hide_panel()
	weapon_select_menu.hide()
	item_select_menu.hide()
	battle_forecast_ui.hide_forecast()
	terrain_info_panel.hide_terrain_info()
	end_turn_panel.hide()

func _manage_terrain_info_panel():
	# Jangan tampilkan panel jika menu lain terlihat
	if action_menu.visible or weapon_select_menu.visible or item_select_menu.visible or is_animating:
		terrain_info_panel.hide_terrain_info()
		return
		
	var mouse_pos = get_global_mouse_position()
	var tile_under_mouse = gridmap.local_to_map(mouse_pos)

	# Pastikan mouse berada dalam batas peta
	var map_rect = Rect2i(gridmap.get_used_rect().position, gridmap.get_used_rect().size)
	if map_rect.has_point(tile_under_mouse):
		# Jika ada unit di bawah mouse, jangan tampilkan panel info terrain
		if _get_unit_under_mouse() != null:
			terrain_info_panel.hide_terrain_info()
			return
		
		var terrain_info = terrain_manager.get_terrain_info(tile_under_mouse)
		
		# Tampilkan info jika petak tidak kosong
		if not terrain_info.is_empty():
			terrain_info_panel.show_terrain_info(terrain_info, mouse_pos)
		else:
			terrain_info_panel.hide_terrain_info()
	else:
		terrain_info_panel.hide_terrain_info()

func get_unit_at_screen_position(screen_pos: Vector2) -> Unit:
	for unit in units_node.get_children():
		if unit is Unit and unit.get_global_rect().has_point(screen_pos):
			return unit
	return null

func start_turn():
	print("--- Babak Baru Dimulai. Giliran Pemain: %s ---" % is_player_turn)

	if is_player_turn:
		# Perbaikan: Mengubah warna pesan menjadi Biru
		await turn_transition_panel.show_turn_message("Your Turn!", Color.BLUE)
		
		# Reset unit pemain untuk giliran baru
		for unit in player_units:
			if is_instance_valid(unit):
				unit.reset_for_new_turn()
		print("Giliran Pemain Dimulai.")

	else:
		# Tampilkan panel "Enemy Turn" dengan efek fade-in
		await turn_transition_panel.show_turn_message("Enemy Turn!", Color.RED)
		
		# Reset unit musuh untuk giliran baru
		for unit in enemy_units:
			if is_instance_valid(unit):
				unit.reset_for_new_turn()
		print("Giliran Musuh Dimulai.")
		ai_turn()

func end_turn():
	if is_ai_processing_turn:
		return

	print("--- Akhir Giliran ---")
	deselect_unit()
	is_player_turn = not is_player_turn
	start_turn()


func next_turn():
	current_turn += 1
	if current_turn >= turn_order.size():
		current_turn = 0

	var unit = turn_order[current_turn]

	if not is_instance_valid(unit):
		next_turn()
		return

	# 🔑 reset defend hanya untuk unit yang gilirannya selesai
	if unit is Unit:
		unit.end_defend()

	if unit.is_player_controlled:
		print("🎮 Player turn:", unit.unit_name)
	else:
		print("🤖 Foes turn:", unit.unit_name)
		enemy_take_turns()

# Kondisi Menang/Kalah
func check_victory_conditions():
	if is_game_over or is_victory:
		return

	# Cek kondisi kekalahan
	if player_units.is_empty():
		print("Thy Fellowship Undone! Felled!.")
		is_game_over = true
		show_defeated_board("Thy Fellowship Undone! Felled!")
		return

	# Cek kondisi kemenangan 'Defeat All' atau 'Lay Low All Who Dare Oppose Thee'
	if (mission_objective == "Defeat All" or mission_objective == "Lay Low All Who Dare Oppose Thee"):
		if enemy_units.is_empty():
			print("All Foes Vanquished! Glory Achieved!")
			is_victory = true
			show_winning_board("All Foes Vanquished! Glory Achieved!")
			return

	# Cek kondisi kemenangan 'Seize'
	elif mission_objective == "Seize":
		# Asumsi unit Lord adalah unit pertama dalam array pemain.
		if not player_units.is_empty():
			var lord_unit = player_units[0]
			if is_instance_valid(lord_unit) and lord_unit.grid_position == seize_tile:
				print("🎉 Objektif 'Seize' terpenuhi! Kemenangan!")
				is_victory = true
				show_winning_board("The lord has seized the throne!")
				return

func highlight_objective():
	print("Fungsi highlight_objective() dipanggil.")
	if mission_objective != "Seize" or not objective_tiles:
		return
	
	if not is_instance_valid(objective_tiles):
		print("⚠️ [DEBUG] ObjectiveTiles node tidak valid!")
		return
	
	var world_pos = grid_to_world_position_perfect(seize_tile)
	objective_tiles.position = world_pos
	
	# --- Kode Debugging Baru ---
	objective_tiles.visible = true
	objective_tiles.play("Penunjuk")
	
	# Tunggu sebentar untuk memastikan animasi punya waktu untuk dimulai
	await get_tree().create_timer(0.1).timeout
	
	print("✅ [DEBUG] Position diatur ke: ", objective_tiles.position)
	print("✅ [DEBUG] Node visible:", objective_tiles.visible)
	print("✅ [DEBUG] Animasi yang sedang diputar:", objective_tiles.animation)
	print("✅ [DEBUG] Apakah sedang bermain?", objective_tiles.is_playing())

# Di dalam GameScene.gd
func show_winning_board(message: String):
	print("Glory Achieved! Pesan: ", message)
	# Ganti baris ini:
	# winning_board.show_victory_message("VICTORY", message)
	
	# Dengan baris ini:
	winning_board.show_message("Glory Achieved", message)
	is_victory = true
	is_game_over = true

func show_defeated_board(message: String):
	print("Felled! Pesan: ", message)
	# Ganti baris ini:
	# defeated_board.show_defeat_message("GAME OVER", message)
	
	# Dengan baris ini:
	defeated_board.show_message("Felled", message)
	is_game_over = true

func enable_player_units():
	for unit in units_node.get_children():
		if unit.is_player_controlled:
			unit.turn_active = true
		else:
			unit.turn_active = false

func enemy_take_turns():
	for unit in units_node.get_children():
		if not unit.is_player_controlled:
			unit.turn_active = true
			await unit.take_turn()  # kamu bisa isi `take_turn()` nanti di unit.gd untuk musuh
			unit.turn_active = false
	await get_tree().create_timer(0.5).timeout  # delay sebelum kembali ke player

func process_enemy_turn():
	# Nanti kamu isi dengan AI enemy
	print("Enemy Turn started")
	await get_tree().create_timer(1.0).timeout
	next_turn()

func _on_end_turn_selected():
	# Hanya panggil end_turn jika saat ini adalah giliran pemain.
	# Ini mencegah bug di mana pemain bisa mengakhiri giliran AI secara paksa.
	if is_player_turn:
		end_turn()

func _on_back_to_menu_selected():
	get_tree().change_scene_to_file("res://Source/Scene/Main_Menu.tscn")

	action_menu.hide()
	selected_unit = null

func take_next_unit_turn():
	if current_turn_index >= turn_units.size():
		next_turn()
		return

	var unit = turn_units[current_turn_index]
	current_turn_index += 1

	await unit.take_turn()
	unit.has_acted = true
	unit.turn_active = false

	take_next_unit_turn()

func activate_next_unit():
	if current_unit_index >= current_turn_units.size():
		print("Ã°Å¸â€Â Semua unit sudah bergerak")
		next_turn()
		return

	var unit = current_turn_units[current_unit_index]
	current_unit_index += 1
	unit.take_turn()

	if not is_player_turn:
		# AI otomatis lanjut ke unit berikutnya setelah selesai
		await unit.ai_take_action()
		unit.has_acted = true
		activate_next_unit()

# Tambahkan DUA fungsi BARU ini di mana saja di dalam GameScene.gd

func _process_single_ai_unit(unit: Unit):
	print("--- AI Memproses Unit: %s ---" % unit.unit_name)
	
	# Panggil AI Controller untuk mendapatkan aksi terbaik
	var best_action = ai_controller.find_best_move_for_unit(unit, player_units, enemy_units)
	
	if best_action.is_empty() or best_action.type == "wait":
		print("[AI] Aksi terbaik: wait. Mengakhiri giliran unit.")
		unit.mark_as_acted()
		is_waiting_for_ai_action = false
	elif best_action.type == "move_only":
		print("[AI] Aksi terbaik: move_only. Target: ", best_action.move_to)
		await move_unit_to_tile_perfect(unit, best_action.move_to)
		unit.mark_as_acted()
		is_waiting_for_ai_action = false
	elif best_action.type == "move_attack":
		print("[AI] Aksi terbaik: move_attack. Pindah ke: ", best_action.move_to, ", Target: ", best_action.attack_target.unit_name)
		await move_and_attack_ai(unit, best_action.move_to, best_action.attack_target)
		unit.mark_as_acted()
		is_waiting_for_ai_action = false
	elif best_action.type == "defend":
		print("[AI] Aksi terbaik: defend. Unit bertahan.")
		unit.start_defend()
		unit.mark_as_acted()
		is_waiting_for_ai_action = false
	elif best_action.type == "heal":
		print("[AI] Aksi terbaik: heal. Unit menggunakan item.")
		unit.use_item("Sanguine Flask")
		unit.mark_as_acted()
		is_waiting_for_ai_action = false
	elif best_action.type == "summon_skeleton":
		print("[AI] Aksi terbaik: summon_skeleton. Lich memanggil Skeleton baru.")
		spawn_unit(skeleton_scene, unit.grid_position, false)
		unit.mark_as_acted()
		is_waiting_for_ai_action = false

func move_and_attack_ai(unit: Unit, move_pos: Vector2i, target: Unit):
	"""
	Fungsi 'koreografer' untuk AI.
	Menjalankan animasi gerak, menunggu selesai, lalu menjalankan serangan.
	"""
	# Jalankan fungsi gerak dan TUNGGU (await) sampai selesai.
	# Fungsi move_unit_to_tile_perfect harus async untuk ini.
	await move_unit_to_tile_perfect(unit, move_pos)
	
	# Beri jeda visual sejenak agar pemain bisa melihat apa yang terjadi.
	await get_tree().create_timer(0.3).timeout
	
	# Setelah gerak selesai, jalankan fungsi pertempuran.
	# Periksa kembali apakah target masih valid sebelum menyerang.
	if is_instance_valid(target):
		await execute_battle_and_cleanup(unit, target, unit.equipped_weapon)
	else:
		# Jika target mati saat unit lain bergerak, tandai saja aksi selesai.
		unit.mark_as_acted()

func _on_ai_unit_action_finished():
	"""
	Dipanggil saat sinyal 'action_finished' diterima dari unit AI.
	Ini adalah "kabel" yang memberitahu state machine untuk lanjut.
	"""
	print("Sinyal Aksi Selesai diterima. Lanjut ke unit AI berikutnya.")
	is_waiting_for_ai_action = false

func _process(delta):
	if is_ai_processing_turn:
		if not is_waiting_for_ai_action:
			if ai_units_to_process.is_empty():
				is_ai_processing_turn = false
				print("Semua unit AI telah beraksi. Mengakhiri giliran.")
				end_turn()
			else:
				var unit_to_process = ai_units_to_process.pop_front()
				if is_instance_valid(unit_to_process):
					is_waiting_for_ai_action = true
					_process_single_ai_unit(unit_to_process)
	
	# --- Logika Battle Forecast Anda tetap di sini ---
	if current_action == "Attack" and selected_unit:
		var mouse_pos = get_global_mouse_position()
		var tile_under_mouse = gridmap.local_to_map(mouse_pos)
		var unit_under_mouse = _get_unit_on_tile(tile_under_mouse)

		if unit_under_mouse and unit_under_mouse.is_player_controlled != selected_unit.is_player_controlled:
			if unit_under_mouse != potential_target:
				potential_target = unit_under_mouse
				# --- PERBAIKAN DI SINI ---
				# Ganti 'forecast' dengan '_calculate_battle_forecast'
				var forecast_data = _calculate_battle_forecast(selected_unit, potential_target)
				# =======================
				battle_forecast_ui.show_forecast(forecast_data)
		else:
			if potential_target != null:
				potential_target = null
				battle_forecast_ui.hide_forecast()
	elif battle_forecast_ui.is_visible():
		battle_forecast_ui.hide_forecast()

func debug_scan_tilemap_around(grid_center: Vector2i, radius: int = 3):
	if not gridmap:
		print("Ã¢ÂÅ’ Gridmap tidak ditemukan!")
		return
	if not $TerrainManager:
		print("Ã¢ÂÅ’ TerrainManager tidak ditemukan!")
		return
	
	var total_layers = gridmap.get_layers_count()
	print("Ã°Å¸â€Â SCAN TILEMAP di sekitar", grid_center, "Radius:", radius, "Total Layer:", total_layers)
	
	for y in range(grid_center.y - radius, grid_center.y + radius + 1):
		for x in range(grid_center.x - radius, grid_center.x + radius + 1):
			var pos = Vector2i(x, y)
			var found_tile = false
			
			for layer in range(total_layers):
				var tile_id = gridmap.get_cell_source_id(layer, pos)
				if tile_id != -1:
					found_tile = true
					var terrain_data = $TerrainManager.terrain_effects.get(tile_id, null)
					if terrain_data:
						print("Ã°Å¸â€œÂ¦ Pos", pos, "(Layer", layer, ") => ID:", tile_id, "| Terrain:", terrain_data.name)
					else:
						print("Ã°Å¸â€œÂ¦ Pos", pos, "(Layer", layer, ") => ID:", tile_id, "| Tidak ada data terrain")
			
			if not found_tile:
				print("Ã¢Â¬Å“ Pos", pos, "kosong di semua layer")

func show_blocked_movement_feedback(tile_pos: Vector2i, terrain_name: String):
	"""Tampilkan feedback visual saat movement diblok"""
	print("Ã°Å¸Å¡Â« Showing blocked movement feedback for:", terrain_name)
	
	# Bisa tambahkan efek visual di sini:
	# - Flash tile merah
	# - Tampilkan pesan
	# - Play sound effect
	
	# Simple feedback - highlight tile merah sebentar
	if attack_range_tiles:  # Pake attack_range_tiles untuk efek merah
		attack_range_tiles.set_cell(0, tile_pos, ATTACK_TILE_ID, Vector2i(0, 0))
		await get_tree().create_timer(0.5).timeout
		attack_range_tiles.clear()

func console_test_movement_at(x: int, y: int):
	"""Fungsi tes untuk menggerakkan unit via console/debugger."""
	if selected_unit == null:
		print("❌ No unit selected! Click on a unit first.")
		return
	
	var target = Vector2i(x, y)
	print("🧪 Testing movement to:", target)
	
	# --- PERBAIKAN DI SINI ---
	# Sekarang kita memberikan DUA argumen yang dibutuhkan:
	# 1. Siapa yang bergerak (selected_unit)
	# 2. Kemana tujuannya (target)
	move_unit_to_tile_perfect(selected_unit, target)
	# =======================

func extract_terrain_from_tiledata(tile_data: TileData) -> Dictionary:
	var custom_terrain = {}
	
	# Try to extract custom data properties
	var properties = ["name", "passable", "movement_cost", "def_bonus", "res_bonus", "avoid_bonus", "healing"]
	
	for prop in properties:
		if tile_data.has_method("get_custom_data"):
			var value = tile_data.get_custom_data(prop)
			if value != null:
				custom_terrain[prop] = value
	
	return custom_terrain
	


func reset_unit_terrain_bonuses(unit: Node) -> void:
	"""Reset all terrain bonuses on a unit"""
	var terrain_properties = [
		"terrain_def_bonus", 
		"terrain_res_bonus", 
		"terrain_avoid_bonus",
		"terrain_def", 
		"terrain_res", 
		"terrain_avoid"
	]
	
	for prop in terrain_properties:
		if prop in unit:
			unit.set(prop, 0)
			print("  ðŸ”„ Reset %s to 0" % prop)

func apply_terrain_bonuses_to_unit(unit: Node, def_bonus: int, res_bonus: int, avoid_bonus: int) -> void:
	"""Apply terrain bonuses to unit with multiple fallback methods"""
	
	# Defense bonus
	if def_bonus != 0:
		var applied = false
		
		# Method 1: Use terrain-specific property
		if "terrain_def_bonus" in unit:
			unit.terrain_def_bonus = def_bonus
			applied = true
			print("  ðŸ›¡ï¸ Terrain defense bonus: +%d (terrain_def_bonus)" % def_bonus)
		
		# Method 2: Use general terrain defense
		elif "terrain_def" in unit:
			unit.terrain_def = def_bonus
			applied = true
			print("  ðŸ›¡ï¸ Terrain defense bonus: +%d (terrain_def)" % def_bonus)
		
		# Method 3: Store in custom property
		elif not applied:
			unit.set_meta("terrain_def_bonus", def_bonus)
			print("  ðŸ›¡ï¸ Terrain defense bonus: +%d (meta)" % def_bonus)
	
	# Resistance bonus
	if res_bonus != 0:
		var applied = false
		
		if "terrain_res_bonus" in unit:
			unit.terrain_res_bonus = res_bonus
			applied = true
			print("  ðŸ”® Terrain resistance bonus: +%d (terrain_res_bonus)" % res_bonus)
		
		elif "terrain_res" in unit:
			unit.terrain_res = res_bonus
			applied = true
			print("  ðŸ”® Terrain resistance bonus: +%d (terrain_res)" % res_bonus)
		
		elif not applied:
			unit.set_meta("terrain_res_bonus", res_bonus)
			print("  ðŸ”® Terrain resistance bonus: +%d (meta)" % res_bonus)
	
	# Avoid bonus
	if avoid_bonus != 0:
		var applied = false
		
		if "terrain_avoid_bonus" in unit:
			unit.terrain_avoid_bonus = avoid_bonus
			applied = true
			print("  ðŸ’¨ Terrain avoid bonus: +%d (terrain_avoid_bonus)" % avoid_bonus)
		
		elif "terrain_avoid" in unit:
			unit.terrain_avoid = avoid_bonus
			applied = true
			print("  ðŸ’¨ Terrain avoid bonus: +%d (terrain_avoid)" % avoid_bonus)
		
		elif not applied:
			unit.set_meta("terrain_avoid_bonus", avoid_bonus)
			print("  ðŸ’¨ Terrain avoid bonus: +%d (meta)" % avoid_bonus)

func apply_terrain_healing_to_unit(unit: Node, healing: int) -> void:
	"""Apply terrain healing to unit"""
	if healing <= 0:
		return
		
	print("  ðŸ’š Terrain healing: +%d HP" % healing)
	
	if unit.has_method("heal"):
		unit.heal(healing)
		print("    Used unit.heal() method")
	elif unit.has_method("take_damage"):
		unit.take_damage(-healing)  # Negative damage = healing
		print("    Used unit.take_damage() with negative value")
	elif "hp" in unit and "max_hp" in unit:
		var old_hp = unit.hp
		unit.hp = min(unit.max_hp, unit.hp + healing)
		var actual_healing = unit.hp - old_hp
		print("    HP: %d -> %d (healed %d)" % [old_hp, unit.hp, actual_healing])
	else:
		print("    âš ï¸ Cannot apply healing - no HP system found")
		
func recalculate_unit_stats(unit: Node) -> void:
	"""Force unit to recalculate its stats"""
	var methods_to_try = [
		"recalculate_stats",
		"update_stats", 
		"refresh_stats",
		"calculate_stats",
		"update_derived_stats"
	]
	
	var method_called = false
	for method_name in methods_to_try:
		if unit.has_method(method_name):
			unit.call(method_name)
			print("  ðŸ”„ Stats updated using %s()" % method_name)
			method_called = true
			break
	
	if not method_called:
		print("  âš ï¸ No stat recalculation method found")
	
	# Force UI update
	await get_tree().process_frame
	update_unit_ui(unit)

func update_unit_ui(unit: Node) -> void:
	"""Update unit UI displays"""
	var ui_nodes = ["StatPanel", "StatsPanel", "UnitPanel", "InfoPanel", "StatusPanel"]
	
	for ui_name in ui_nodes:
		if unit.has_node(ui_name):
			var ui_panel = unit.get_node(ui_name)
			if ui_panel.has_method("refresh"):
				ui_panel.refresh(unit)
				print("  ðŸ–¥ï¸ %s refreshed" % ui_name)
			elif ui_panel.has_method("update"):
				ui_panel.update()
				print("  ðŸ–¥ï¸ %s updated" % ui_name)

func get_terrain_symbol(terrain_info: Dictionary) -> String:
	"""Get single character symbol for terrain type"""
	if terrain_info.size() == 0:
		return "?"
	
	var name = terrain_info.get("name", "").to_lower()
	
	if "grass" in name or "plain" in name:
		return "."
	elif "forest" in name:
		return "T"
	elif "mountain" in name:
		return "^"
	elif "water" in name:
		return "~"
	elif "wall" in name:
		return "#"
	elif "fort" in name:
		return "F"
	elif "desert" in name:
		return "d"
	elif "bridge" in name:
		return "="
	else:
		return "?"
		
func console_test_terrain_effects():
	"""Test terrain effects on selected unit - call from debugger"""
	if not selected_unit:
		print("âŒ No unit selected! Click on a unit first.")
		return
	
	var grid_pos = Vector2i(0, 0)
	if "grid_position" in selected_unit:
		grid_pos = selected_unit.grid_position
	elif "tile_pos" in selected_unit:
		grid_pos = selected_unit.tile_pos
	else:
		grid_pos = world_to_grid_position_perfect(selected_unit.global_position)
	
	print("ðŸ§ª TESTING TERRAIN EFFECTS")
	print("Unit: %s" % selected_unit.name)
	print("Position: %s" % grid_pos)
	
	# Show unit stats before
	print_unit_stats(selected_unit, "BEFORE")
	
	# Apply terrain effects
	apply_terrain_effects_to_unit(selected_unit, grid_pos)
	
	# Show unit stats after
	await get_tree().process_frame
	print_unit_stats(selected_unit, "AFTER")

func console_apply_terrain_to_selected():
	"""Apply terrain effects to currently selected unit"""
	if not selected_unit:
		print("Ã¢ÂÅ’ No unit selected!")
		return
	
	var grid_pos = Vector2i(0, 0)
	if "grid_position" in selected_unit:
		grid_pos = selected_unit.grid_position
	elif "tile_pos" in selected_unit:
		grid_pos = selected_unit.tile_pos
	else:
		grid_pos = world_to_grid_position_perfect(selected_unit.global_position)
	
	print("Ã°Å¸Â§Âª Testing terrain effects on %s at %s" % [selected_unit.name, grid_pos])
	apply_terrain_effects_to_unit(selected_unit, grid_pos)

func print_unit_stats(unit: Node, label: String):
	"""Print unit stats for debugging"""
	print("\nðŸ“Š UNIT STATS %s:" % label)
	
	var stats_to_check = ["hp", "max_hp", "str", "mag", "def", "res", "spd", "skl", "lck"]
	var terrain_stats = ["terrain_def_bonus", "terrain_res_bonus", "terrain_avoid_bonus"]
	
	for stat in stats_to_check:
		if stat in unit:
			print("  %s: %d" % [stat.to_upper(), unit.get(stat)])
	
	for stat in terrain_stats:
		if stat in unit:
			print("  %s: %d" % [stat.to_upper(), unit.get(stat)])
		elif unit.has_meta(stat):
			print("  %s: %d (meta)" % [stat.to_upper(), unit.get_meta(stat)])
			

func console_force_terrain_on_selected(terrain_type: String):
	"""Force specific terrain effects on selected unit"""
	if not selected_unit:
		print("âŒ No unit selected!")
		return
	
	var test_terrain = {}
	match terrain_type.to_lower():
		"forest":
			test_terrain = {"name": "Forest", "def_bonus": 1, "res_bonus": 0, "avoid_bonus": 20, "healing": 0}
		"fort":
			test_terrain = {"name": "Fort", "def_bonus": 2, "res_bonus": 0, "avoid_bonus": 10, "healing": 20}
		"desert":
			test_terrain = {"name": "Desert", "def_bonus": 0, "res_bonus": 0, "avoid_bonus": -10, "healing": 0}
		_:
			test_terrain = {"name": "Grass", "def_bonus": 0, "res_bonus": 0, "avoid_bonus": 0, "healing": 0}
	
	print("ðŸ§ª Forcing %s terrain on %s" % [test_terrain.name, selected_unit.name])
	
	# Reset first
	reset_unit_terrain_bonuses(selected_unit)
	
	# Apply test terrain
	apply_terrain_bonuses_to_unit(
		selected_unit, 
		test_terrain.get("def_bonus", 0), 
		test_terrain.get("res_bonus", 0), 
		test_terrain.get("avoid_bonus", 0)
	)
	
	if test_terrain.get("healing", 0) > 0:
		apply_terrain_healing_to_unit(selected_unit, test_terrain.healing)
	
	recalculate_unit_stats(selected_unit)

# Fungsi untuk AI eksekusi 1 unit
func ai_take_turn(_unit):
	var game_state = self  # simplifikasi, game_state = kondisi GameScene sekarang
	var score_minimax = ai_controller.minimax(game_state, ai_controller.max_depth, true)
	var score_approx = ai_controller.minimax_approx(game_state, ai_controller.max_depth, true)
	print("AI Minimax Score:", score_minimax)
	print("AI Minimax Approx Score:", score_approx)

func ai_turn():
	ai_units_to_process.clear()
	for unit in enemy_units:
		if is_instance_valid(unit) and not unit.has_acted:
			ai_units_to_process.append(unit)
	
	if ai_units_to_process.is_empty():
		end_turn()
		return
	
	is_ai_processing_turn = true

# Tambahkan fungsi minimax murni
func ai_turn_minimax():
	for unit in get_tree().get_nodes_in_group("enemy_units"):  # asumsikan musuh dimasukkan ke group ini
		print("AI (Minimax) turn for:", unit.unit_name)
		ai_take_turn(unit)

# Tambahkan fungsi minimax approximation
func ai_turn_minimax_approx():
	for unit in get_tree().get_nodes_in_group("enemy_units"):
		print("AI (Minimax Approx) turn for:", unit.unit_name)
		ai_take_turn(unit)

# Ganti fungsi get_reachable_tiles yang sudah ada dengan kode ini
func get_reachable_tiles(unit_data) -> Array[Vector2i]:
	var reachable_tiles: Array[Vector2i] = []
	if not unit_data:
		return reachable_tiles
	
	var start_pos: Vector2i
	var move_points: int
	var is_current_unit_player: bool = false
	
	if unit_data is Unit:
		start_pos = unit_data.grid_position
		move_points = unit_data.mov
		is_current_unit_player = unit_data.is_player_controlled
	elif typeof(unit_data) == TYPE_DICTIONARY:
		if unit_data.has("grid_position") and unit_data.has("mov"):
			start_pos = unit_data["grid_position"]
			move_points = unit_data["mov"]
			is_current_unit_player = unit_data.is_player_controlled
		else:
			return reachable_tiles
	else:
		return reachable_tiles
	
	var frontier = [start_pos]
	var cost_so_far = {start_pos: 0}
	
	var i = 0
	while i < frontier.size():
		var current_pos = frontier[i]
		i += 1
		
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next_pos = current_pos + direction
			
			var map_rect = Rect2i(gridmap.get_used_rect().position, gridmap.get_used_rect().size)
			if not map_rect.has_point(next_pos):
				continue
			
			var terrain_info = terrain_manager.get_terrain_info(next_pos)
			var movement_cost = terrain_info.get("movement_cost", 1)
			
			if not terrain_info.get("passable", true):
				movement_cost = 999
			
			var new_cost = cost_so_far[current_pos] + movement_cost
			var unit_on_tile = _get_unit_on_tile(next_pos)
			
			var is_blocked = false
			if unit_on_tile != null:
				if unit_on_tile.is_player_controlled != is_current_unit_player:
					is_blocked = true
				else:
					# Unit teman tidak memblokir pergerakan, hanya tidak bisa menjadi tujuan akhir.
					is_blocked = false
			
			if new_cost <= move_points and not is_blocked:
				if not cost_so_far.has(next_pos) or new_cost < cost_so_far[next_pos]:
					cost_so_far[next_pos] = new_cost
					frontier.append(next_pos)
	
	# Perbaikan: Logika ini memfilter petak yang ditempati unit teman agar tidak menjadi tujuan akhir.
	for pos in cost_so_far.keys():
		var unit_at_pos = _get_unit_on_tile(pos)
		if unit_at_pos == null or unit_at_pos.is_player_controlled != is_current_unit_player:
			if pos != start_pos:
				reachable_tiles.append(pos)
	
	return reachable_tiles

func _calculate_path(start_pos: Vector2i, end_pos: Vector2i) -> Array[Vector2i]:
	var open_set = [start_pos]
	var came_from: Dictionary = {start_pos: null}
	var cost_so_far: Dictionary = {start_pos: 0}
	
	while open_set.size() > 0:
		var current = open_set.pop_front()
		
		if current == end_pos:
			var path: Array[Vector2i] = [current]
			while came_from.has(current) and came_from[current] != null:
				current = came_from[current]
				path.append(current)
			path.reverse()
			return path
			
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next_pos = current + direction
			
			var map_rect = Rect2i(gridmap.get_used_rect().position, gridmap.get_used_rect().size)
			if not map_rect.has_point(next_pos):
				continue

			var terrain_info = terrain_manager.get_terrain_info(next_pos)
			var movement_cost = terrain_info.get("movement_cost", 1)
			
			if not terrain_info.get("passable", true):
				movement_cost = 999
				
			var new_cost = cost_so_far[current] + movement_cost
			
			if not cost_so_far.has(next_pos) or new_cost < cost_so_far[next_pos]:
				cost_so_far[next_pos] = new_cost
				came_from[next_pos] = current
				
				var priority = new_cost + abs(end_pos.x - next_pos.x) + abs(end_pos.y - next_pos.y)
				open_set.append(next_pos)
				# Panggilan yang diperbaiki: gunakan .bind() untuk meneruskan kamus
				open_set.sort_custom(Callable(self, "_sort_by_cost").bind(cost_so_far))
				
	return []

func _sort_by_cost(a, b, cost_so_far):
	# Mengembalikan true jika 'a' lebih kecil dari 'b'
	return cost_so_far[a] < cost_so_far[b]


func _calculate_battle_forecast(attacker: Unit, defender: Unit) -> Dictionary:
	var forecast = {
		"attacker_unit": attacker,  # Perbaikan: Tambahkan referensi unit di sini
		"defender_unit": defender,  # Perbaikan: Tambahkan referensi unit di sini
		"attacker_damage": 0,
		"attacker_hit": 0,
		"can_counter": false,
		"defender_damage": 0,
		"defender_hit": 0,
	}

	const DEFEND_BONUS = 2

	var weapon = attacker.equipped_weapon
	if not weapon: return forecast

	# --- Kalkulasi Serangan Awal ---
	var bonus = _get_weapon_triangle_bonus(weapon.weapon_type, defender.equipped_weapon.weapon_type if defender.equipped_weapon else "")
	var hit_rate = weapon.accuracy + (attacker.skl * 2) + (attacker.lck / 2) + bonus.accuracy
	var avoid = (defender.spd * 2) + defender.lck
	forecast.attacker_hit = clamp(hit_rate - avoid, 0, 100)

	var damage = 0
	var final_defender_def = defender.def
	var final_defender_res = defender.res
	
	if defender.is_defending:
		final_defender_def += DEFEND_BONUS
		final_defender_res += DEFEND_BONUS

	if weapon.is_magic:
		damage = weapon.power + attacker.mag - final_defender_res
	else:
		damage = weapon.power + attacker.str - final_defender_def
	damage += bonus.damage
	forecast.attacker_damage = max(damage, 0)

	# --- Kalkulasi Serangan Balasan ---
	var distance = abs(defender.grid_position.distance_to(attacker.grid_position))
	if defender.hp > 0 and defender.equipped_weapon != null and distance <= defender.equipped_weapon.range:
		forecast.can_counter = true
		var counter_weapon = defender.equipped_weapon
		var counter_bonus = _get_weapon_triangle_bonus(counter_weapon.weapon_type, weapon.weapon_type)

		var counter_hit = counter_weapon.accuracy + (defender.skl * 2) + (defender.lck / 2) + counter_bonus.accuracy
		var attacker_avoid = (attacker.spd * 2) + attacker.lck
		forecast.defender_hit = clamp(counter_hit - attacker_avoid, 0, 100)

		var counter_damage = 0
		var final_attacker_def = attacker.def
		var final_attacker_res = attacker.res

		if attacker.is_defending:
			final_attacker_def += DEFEND_BONUS
			final_attacker_res += DEFEND_BONUS

		if counter_weapon.is_magic:
			counter_damage = counter_weapon.power + defender.mag - final_attacker_res
		else:
			counter_damage = counter_weapon.power + defender.str - final_attacker_def
		counter_damage += counter_bonus.damage
		forecast.defender_damage = max(counter_damage, 0)

	return forecast

func _on_ai_algorithm_selected(algo_name: String):
	"""Dipanggil saat pemain memilih algoritma dari EndTurnPanel."""
	ai_algorithm = algo_name
	print("GameScene: Pilihan algoritma AI diubah menjadi -> ", ai_algorithm)

#Camera
func _move_camera_to_unit(unit: Unit):
	# Dapatkan posisi piksel dari unit di dalam map
	var target_position = unit.global_position
	
	# Buat Tween baru untuk pergerakan kamera yang mulus
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(game_camera, "global_position", target_position, 0.5)

func _calculate_damage_simulated(attacker: Unit, defender: Unit) -> int:
	if not attacker or not defender or not attacker.equipped_weapon:
		return 0
	
	var weapon = attacker.equipped_weapon
	var damage = 0
	
	if weapon.is_magic:
		damage = weapon.power + attacker.mag - defender.res
	else:
		damage = weapon.power + attacker.str - defender.def
	
	damage = max(damage, 0)
	return damage
