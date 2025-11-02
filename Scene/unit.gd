extends CharacterBody2D
class_name Unit

signal unit_died(unit)
signal action_finished
signal stats_changed

@export var unit_name: String = "TestUnit"
@export var unit_type: String
@export var is_player_controlled: bool = false
@export var auto_position: bool = false  # Selalu false untuk mencegah spawn otomatis
@onready var use_item_reset_timer: Timer = $UseItemResetTimer

# Ambil node dari scene yang sedang aktif
@onready var terrain_manager: TerrainManager = get_tree().current_scene.get_node("TerrainManager")
@onready var gridmap: TileMap = get_tree().current_scene.get_node("Gridmap")
 # ganti sesuai path GridMap kamu

@export var hp: int
@export var max_hp: int
@export var str: int
@export var mag: int
@export var skl: int
@export var spd: int
@export var lck: int
@export var def: int
@export var res: int
@export var mov: int
@export var attack: int
@export var defense: int
@export var speed: int
@export var move_range: int
@export var team: int = 0
@export var atr = 1 #attack range
@export var avoid: int 
@export var weapon_inventory: Array[WeaponResource]
@export var equipped_index: int = 0
@export var revive_count: int = 1
@export var is_in_safe_position: bool = true
@export var ally_count: int = 0

var weapon_list: Array[Resource] = []
var equipped_weapon: Resource = null
var grid_position: Vector2i = Vector2i(0, 0)
var position_in_grid: Vector2i = Vector2i(0, 0)
var weapon_select_menu_active: bool = false
var items: Array[Resource] = []
var item_uses: Dictionary = {}
var current_hp: int  # This will be synced with hp
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@export var attack_sfx_path: String = "" 
@export var heal_sfx_path: String = ""

# MOVEMENT VARIABLES
var tile_size: int = 64
var is_moving: bool = false

# --- Variabel untuk Sistem Bertahan ---
var is_defending: bool = false
var original_def: int = 0
var original_res: int = 0
var defend_bonus := 0 # Mulai dari 0
const DEFEND_BONUS_VALUE: int = 2

# Bonus stat saat bertahan, sesuai skripsi Anda. Ubah jika nilainya berbeda.
const DEFEND_BONUS: int = 2 

# TERRAIN EFFECTS - UNIFIED SYSTEM
var terrain_def_bonus := 0
var terrain_res_bonus := 0
var terrain_avoid_bonus := 0
var terrain_move_cost := 1
var terrain_healing_applied := false
var current_terrain_info: Dictionary = {}
var terrain_healing := 0

#var turn_active: bool = true
var status_effects: Array[String] = []  # Status effects like poison, etc.
var experience_points: int = 0
var level: int = 1

# === Status per giliran ===
var has_acted: bool = false
var turn_active: bool = false
var current_movement_cost: int = 0
var has_moved: bool = false

func _ready():
	print("=== UNIT INITIALIZATION ===")
	print("Unit:", unit_name, " Type:", unit_type)
	print("Is Player Controlled:", is_player_controlled)
	
	auto_position = false
	
	# 🔧 FIX: Proper HP initialization
	init_unit()  # Call init_unit first to set max_hp and hp
	
	# Ensure HP is properly set
	if max_hp <= 0:
		max_hp = 12  # Default fallback
	
	if hp <= 0:
		hp = max_hp
	
	# Sync current_hp with hp
	current_hp = hp
	
	print("🩺 HP Initialization - HP: %d/%d, current_hp: %d" % [hp, max_hp, current_hp])

	if weapon_list.size() > 0 and equipped_weapon == null:
		equipped_weapon = weapon_list[0]

	if sprite:
		sprite.position = Vector2.ZERO
		if not sprite.animation_finished.is_connected(_on_animation_finished):
			sprite.animation_finished.connect(_on_animation_finished)

	if has_node("UseItemResetTimer"):
		$UseItemResetTimer.timeout.connect(_on_use_item_timer_timeout)

	play_idle()
	
	print("Initial Position:", position)
	print("Initial Grid:", grid_position)
	print("Tile Size:", tile_size)
	print("Auto Position:", auto_position)
	print("=======================")

func init_unit():
	"""Initialize unit with default values - override in individual unit scripts"""
	if tile_size <= 0:
		tile_size = 64
	auto_position = false

# === TERRAIN EFFECTS SYSTEM ===

# Di unit.gd
func apply_terrain_effect(terrain_info: Dictionary) -> void:
	print("🌱 Menerapkan efek terrain pada %s..." % unit_name)

	# --- LANGKAH 1: RESET BONUS LAMA ---
	# Kurangi bonus terrain sebelumnya dari stat dasar
	def -= terrain_def_bonus
	res -= terrain_res_bonus
	avoid -= terrain_avoid_bonus

	# Reset variabel bonus terrain
	terrain_def_bonus = 0
	terrain_res_bonus = 0
	terrain_avoid_bonus = 0
	terrain_move_cost = 1

	if terrain_info.is_empty():
		print("✅ Efek terrain direset.")
		return

	# --- LANGKAH 2: TERAPKAN BONUS BARU ---
	# Simpan informasi terrain baru
	current_terrain_info = terrain_info

	# Dapatkan nilai bonus baru
	terrain_def_bonus = terrain_info.get("def_bonus", 0)
	terrain_res_bonus = terrain_info.get("res_bonus", 0)
	terrain_avoid_bonus = terrain_info.get("avoid_bonus", 0)
	terrain_move_cost = terrain_info.get("movement_cost", 1)

	# Tambahkan bonus baru ke stat dasar unit
	def += terrain_def_bonus
	res += terrain_res_bonus
	avoid += terrain_avoid_bonus # Pastikan variabel `avoid` ada di Unit.gd

	print("🌱 Bonus baru diterapkan: DEF+%d, RES+%d, AVOID+%d" % [terrain_def_bonus, terrain_res_bonus, terrain_avoid_bonus])

	# Tangani healing jika ada
	if terrain_info.get("healing", 0) > 0:
		var heal_amount = int(max_hp * (terrain_info.get("healing") / 100.0))
		heal(heal_amount)

func update_terrain_effect_from_position(tile_pos: Vector2i) -> void:
	if terrain_manager and terrain_manager.has_method("get_terrain_info"):
		var terrain_info = terrain_manager.get_terrain_info(tile_pos)
		apply_terrain_effect(terrain_info)

func reset_terrain_effects() -> void:
	# Hilangkan bonus lama dari terrain
	def -= terrain_def_bonus
	res -= terrain_res_bonus
	avoid -= terrain_avoid_bonus

	# Reset nilai bonus
	terrain_def_bonus = 0
	terrain_res_bonus = 0
	terrain_avoid_bonus = 0
	terrain_move_cost = 1
	current_terrain_info = {}
	terrain_healing_applied = false

func get_current_terrain_effects() -> Dictionary:
	"""Get current terrain effects for display"""
	var effects = {}
	
	if terrain_def_bonus != 0:
		effects["Defense"] = "+%d" % terrain_def_bonus
	if terrain_res_bonus != 0:
		effects["Resistance"] = "+%d" % terrain_res_bonus
	if terrain_avoid_bonus != 0:
		effects["Avoid"] = "+%d%%" % terrain_avoid_bonus
	if current_terrain_info.has("healing"):
		effects["Healing"] = "%d%% HP/turn" % current_terrain_info["healing"]
	if terrain_move_cost != 1:
		effects["Move Cost"] = str(terrain_move_cost)
	
	return effects

func can_pass_terrain(terrain_info: Dictionary) -> bool:
	"""Check if this unit can pass through specific terrain"""
	if terrain_info.is_empty():
		return true
	
	# Check if terrain is passable
	if terrain_info.has("passable") and not terrain_info["passable"]:
		return false
	
	# Special unit types can override terrain rules
	var movement_type = get_movement_type()
	
	match movement_type:
		"Flying":
			return true  # Flying units ignore most terrain restrictions
		"Cavalry":
			# Cavalry might have restrictions on certain terrain
			if terrain_info.has("no_cavalry") and terrain_info["no_cavalry"]:
				return false
		_:  # Infantry
			pass
	
	return true

func get_terrain_movement_cost(base_cost: int) -> int:
	"""Get movement cost modified by unit type and current terrain"""
	var movement_type = get_movement_type()
	
	match movement_type:
		"Flying":
			return 1  # Flying units ignore terrain
		"Cavalry":
			# Cavalry has penalties on certain terrain
			if current_terrain_info.has("cavalry_penalty"):
				return base_cost + current_terrain_info["cavalry_penalty"]
		_:  # Infantry
			pass
	
	return base_cost

# === NEW REQUIRED FUNCTIONS ===

func get_display_name() -> String:
	return unit_name

func get_hp_ratio() -> float:
	return float(hp) / max_hp if max_hp > 0 else 0.0  # 🔧 FIX: Use hp instead of current_hp

func get_movement_range() -> int:
	return move_range if move_range > 0 else mov

func get_attack_range() -> int:
	var weapon = get_equipped_weapon()
	if weapon and "range" in weapon:
		return weapon.range
	return 1  # Default range

func get_attack_power() -> int:
	var weapon = get_equipped_weapon()
	var weapon_power = 0
	if weapon and "power" in weapon:
		weapon_power = weapon.power
	return weapon_power + attack if attack > 0 else weapon_power + str

func get_defense() -> int:
	var base_def = defense if defense > 0 else def
	return base_def + terrain_def_bonus + defend_bonus

func get_resistance() -> int:
	return res + terrain_res_bonus + defend_bonus

func get_speed() -> int:
	return speed if speed > 0 else spd

func is_alive() -> bool:
	return hp > 0  # 🔧 FIX: Use hp instead of current_hp

func heal(amount: int) -> void:
	var old_hp = hp
	hp = min(max_hp, hp + amount)
	current_hp = hp  # 🔧 FIX: Sync current_hp with hp
	
	print("💚 %s heals for %d HP! HP: %d -> %d" % [unit_name, amount, old_hp, hp])

func get_weapon_list() -> Array[WeaponResource]:
	var weapon_resources: Array[WeaponResource] = []
	for weapon in weapon_inventory:
		weapon_resources.append(weapon)
	return weapon_resources

func get_equipped_weapon() -> WeaponResource:
	if equipped_index >= 0 and equipped_index < weapon_inventory.size():
		return weapon_inventory[equipped_index]
	# Fallback to old system
	if equipped_weapon:
		return equipped_weapon
	return null

func equip_weapon(index: int) -> void:
	if index >= 0 and index < weapon_inventory.size():
		equipped_index = index
		equipped_weapon = weapon_inventory[index]  # Sync with old system
		print("⚔️ %s equipped %s" % [unit_name, weapon_inventory[index].name if "name" in weapon_inventory[index] else "weapon"])

func get_team() -> int:
	return team

func set_grid_position(pos: Vector2i) -> void:
	position_in_grid = pos
	grid_position = pos  # Sync with old system

func get_grid_position() -> Vector2i:
	return position_in_grid if position_in_grid != Vector2i.ZERO else grid_position

func get_weapon_range() -> int:
	return get_attack_range()

# === PERFECT POSITIONING SYSTEM (kept from original) ===

func set_perfect_grid_position(tile_position: Vector2i) -> void:
	if gridmap == null:
		print("❌ GridMap tidak ditemukan!")
		return
	var world_pos = gridmap.map_to_local(tile_position)
	global_position = world_pos

func move_one_step_perfect(target_grid: Vector2i, tilemap_reference: TileMap):
	"""Move one step with PERFECT grid alignment"""
	print("🎯 === PERFECT SINGLE STEP ===")
	print("From Grid: ", get_grid_position(), " Position: ", position)
	print("To Grid: ", target_grid)

	var target_position: Vector2
	
	if tilemap_reference and tilemap_reference.tile_set:
		target_position = tilemap_reference.map_to_local(target_grid)
		tile_size = tilemap_reference.tile_set.tile_size.x
		print("Using tilemap for target: ", target_position)
	else:
		target_position = Vector2(
			target_grid.x * tile_size + (tile_size / 2.0),
			target_grid.y * tile_size + (tile_size / 2.0)
		)
		print("Using manual calculation for target: ", target_position)

	var movement_vector = target_position - position
	var direction = get_movement_direction(movement_vector)
	print("🎬 Animation Direction: ", direction)

	play_walk(direction)

	var tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", target_position, 0.4)

	set_grid_position(target_grid)

	await tween.finished
	position = target_position
	
	print("✅ Perfect step complete!")
	print("Final Position: ", position)
	print("Final Grid: ", get_grid_position())
	print("=== END PERFECT STEP ===\n")


func get_movement_direction(movement_vector: Vector2) -> String:
	"""Get animation direction based on movement vector"""
	if abs(movement_vector.x) > abs(movement_vector.y):
		return "right" if movement_vector.x > 0 else "left"
	else:
		return "down" if movement_vector.y > 0 else "up"

# === ENHANCED ANIMATION SYSTEM ===

func play_walk(direction: String):
	if not sprite: 
		print("⚠ No AnimatedSprite2D found!")
		return
		
	print("🎭 Playing walk animation: ", direction)
	
	var animation_name = ""
	match direction:
		"up": animation_name = "Walk Up"
		"down": animation_name = "Walk Down"
		"left": animation_name = "Walk Left"
		"right": animation_name = "Walk Right"
	
	if sprite.sprite_frames and sprite.sprite_frames.has_animation(animation_name):
		sprite.play(animation_name)
		print("✅ Playing: ", animation_name)
	else:
		print("⚠ Animation missing: ", animation_name)
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("Walk"):
			sprite.play("Walk")

func _on_animation_finished():
	if not sprite: return
	
	var current_anim = sprite.animation
	if current_anim in ["Attack", "Defend", "Use Item", "Hurt", "Death"]:
		if current_anim != "Death":  # Don't return to idle after death
			play_idle()

func play_idle():
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("Idle"):
		sprite.play("Idle")
		print("🎭 Playing: Idle")

func play_attack():
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("Attack"):
		sprite.play("Attack")
		print("🎭 Playing: Attack")

func play_defend():
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("Defend"):
		sprite.play("Defend")
		print("🎭 Playing: Defend")

func play_use_item():
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("Use Item"):
		sprite.play("Use Item")
		# Setelah animasi dimulai, jalankan timer
		if use_item_reset_timer:
			use_item_reset_timer.start()

# === FIXED ANIMATION SYSTEM FOR UNIT ===

func play_hurt():
	"""Play hurt animation with 100% GUARANTEED color reset - ULTIMATE FIX"""
	print("🎭 Playing GUARANTEED hurt animation for: %s" % unit_name)
	
	if not sprite:
		print("⚠ No sprite found!")
		return
	
	# CRITICAL: Stop any existing timers first
	if has_node("HurtColorTimer"):
		$HurtColorTimer.stop()
		$HurtColorTimer.queue_free()
	
	# Play hurt animation if available
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("Hurt"):
		sprite.play("Hurt")
		print("  Playing Hurt animation")
	else:
		print("  No Hurt animation, using color flash only")
	
	# Flash red immediately
	sprite.modulate = Color.RED
	print("  Applied red color: %s" % sprite.modulate)
	
	# Create new timer with guaranteed cleanup
	var hurt_timer = Timer.new()
	hurt_timer.name = "HurtColorTimer"
	hurt_timer.wait_time = 0.15  # Shorter duration
	hurt_timer.one_shot = true
	hurt_timer.timeout.connect(_on_hurt_guaranteed_reset)
	add_child(hurt_timer)
	hurt_timer.start()

func _on_hurt_guaranteed_reset():
	"""GUARANTEED color restoration - cannot fail"""
	print("🎨 GUARANTEED color restore for: %s" % unit_name)
	
	if not sprite:
		return
	
	# Multiple restoration attempts
	for attempt in range(5):
		sprite.modulate = Color.WHITE
		sprite.self_modulate = Color.WHITE
		
		# Clear any material effects
		if sprite.material:
			sprite.material = null
		
		await get_tree().create_timer(0.02).timeout
		print("  Restore attempt %d: %s" % [attempt + 1, sprite.modulate])
	
	# Force idle animation
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("Idle"):
		sprite.play("Idle")
		print("  Forced Idle animation")
	
	# Clean up timer
	if has_node("HurtColorTimer"):
		$HurtColorTimer.queue_free()
	
	# Final verification
	call_deferred("_verify_color_reset")

func _verify_color_reset():
	"""Final verification that color was reset"""
	if sprite:
		if sprite.modulate != Color.WHITE:
			print("🚨 Color still not white! Emergency fix...")
			sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)  # Explicit white
			sprite.self_modulate = Color(1.0, 1.0, 1.0, 1.0)
		
		print("✅ Final color verification: %s" % sprite.modulate)

func emergency_color_fix():
	"""Emergency function to fix stuck red color"""
	print("🚨 EMERGENCY COLOR FIX for: %s" % unit_name)
	
	if not sprite:
		return
	
	# Stop all animations and timers
	if sprite.is_playing():
		sprite.stop()
	
	# Remove all hurt-related timers
	var children_to_remove = []
	for child in get_children():
		if child.name.contains("HurtColorTimer") or child.name.contains("DeathDelayTimer"):
			children_to_remove.append(child)
	
	for child in children_to_remove:
		child.queue_free()
	
	# Force normal appearance
	sprite.modulate = Color.WHITE
	sprite.self_modulate = Color.WHITE
	sprite.material = null
	
	# Force idle animation
	play_idle()
	
	print("✅ Emergency fix complete! Color: %s" % sprite.modulate)

# === TURN MANAGEMENT ===

func take_turn() -> void:
	turn_active = true
	
	# Reset terrain healing flag at start of turn
	terrain_healing_applied = false

	if is_player_controlled:
		print("%s's turn (player)" % unit_name)
		# Pemain akan mengontrol aksi, tunggu input lewat UI
	else:
		print("%s's turn (AI)" % unit_name)
		await ai_take_action()
		has_acted = true
		turn_active = false
		
func ai_take_action() -> void:
	print("[AI] %s sedang mengambil aksi..." % unit_name)
	await get_tree().create_timer(1.0).timeout
	print("[AI] %s selesai bergerak (dummy)" % unit_name)

func start_turn():
	"""Called at the start of unit's turn"""
	has_acted = false
	remove_defend_bonus()
	terrain_healing_applied = false  # Reset healing flag
	print("🔥 %s turn started" % unit_name)

func end_turn():
	"""Called at the end of unit's turn"""
	has_acted = true
	print("🔥 %s turn ended" % unit_name)

func can_act() -> bool:
	"""Check if unit can still act this turn"""
	return not has_acted and is_alive()

func handle_death():
	"""
	Menangani apa yang terjadi ketika HP unit mencapai 0.
	Memancarkan sinyal dan menghapus unit dari scene.
	"""
	print("☠️ %s has been defeated!" % unit_name)
	
	# Kirim sinyal ke GameScene bahwa unit ini telah mati
	emit_signal("unit_died", self)

func take_damage(damage: int) -> void:
	"""Take damage with guaranteed visual reset"""
	var old_hp = hp
	hp = max(0, hp - damage)
	current_hp = hp
	
	print("💔 %s takes %d damage! HP: %d -> %d" % [unit_name, damage, old_hp, hp])
	
	play_hurt()
	
	call_deferred("_setup_damage_reset_failsafe")
	
	# Check for death - INI BAGIAN YANG DIPERBARUI
	if hp <= 0:
		handle_death() # Panggil fungsi handle_death, bukan hanya print

func _setup_damage_reset_failsafe():
	"""Setup failsafe to ensure unit returns to normal after damage"""
	await get_tree().create_timer(1.0).timeout  # Wait 1 second
	
	# Failsafe: ensure unit is back to normal
	if sprite and sprite.modulate != Color.WHITE:
		print("🛡️ Failsafe triggered for %s - forcing normal color" % unit_name)
		emergency_color_fix()

func force_normal_state():
	"""Force unit to completely normal state - can be called externally"""
	print("🔧 Forcing %s to normal state" % unit_name)
	
	if sprite:
		# Stop everything
		sprite.stop()
		
		# Clear all color effects
		sprite.modulate = Color.WHITE
		sprite.self_modulate = Color.WHITE
		sprite.material = null
		
		# Force idle
		play_idle()
		
		# Remove stuck timers
		var timers_to_remove = []
		for child in get_children():
			if child is Timer and ("Hurt" in child.name or "Death" in child.name):
				timers_to_remove.append(child)
		
		for timer in timers_to_remove:
			timer.stop()
			timer.queue_free()
	
	print("✅ %s forced to normal state" % unit_name)

# === ENHANCED COUNTER ATTACK SYSTEM ===

func can_counter_attack_enhanced(attacker: Unit) -> bool:
	"""Enhanced counter attack check with proper range calculation"""
	var our_weapon = get_equipped_weapon()
	if not our_weapon:
		print("⚠ %s has no weapon to counter with" % unit_name)
		return false
	
	if not is_alive():
		print("⚠ %s is not alive, cannot counter" % unit_name)
		return false
	
	# Get positions
	var our_pos = get_grid_position()
	var their_pos = attacker.get_grid_position()
	
	# Calculate Manhattan distance
	var distance = abs(our_pos.x - their_pos.x) + abs(our_pos.y - their_pos.y)
	
	# Get our weapon range
	var our_range = 1
	if "range" in our_weapon:
		our_range = our_weapon.range
	
	var can_counter = distance <= our_range
	
	print("🔍 Counter check for %s:" % unit_name)
	print("  Our position: %s, Their position: %s" % [our_pos, their_pos])
	print("  Distance: %d, Our weapon range: %d" % [distance, our_range])
	print("  Can counter: %s" % can_counter)
	
	return can_counter

func get_counter_damage(target: Unit) -> int:
	"""Calculate damage for counter attack"""
	var weapon = get_equipped_weapon()
	if not weapon:
		return 0
	
	var weapon_might = weapon.power if "power" in weapon else 0
	var is_magic = weapon.is_magic if "is_magic" in weapon else false
	
	# Use appropriate attack stat
	var attack_stat = mag if is_magic else str
	var attack_power = weapon_might + attack_stat
	
	# Use appropriate defense stat from target
	var defense_stat = target.get_resistance() if is_magic else target.get_defense()
	
	var damage = max(attack_power - defense_stat, 0)
	
	print("🗡️ %s counter damage calculation:" % unit_name)
	print("  Weapon: %s (Might: %d)" % [weapon.name if "name" in weapon else "Unknown", weapon_might])
	print("  Attack power: %d, Target defense: %d" % [attack_power, defense_stat])
	print("  Final damage: %d" % damage)
	
	return damage

# === ENHANCED COMBAT SYSTEM ===

func get_accuracy() -> int:
	"""Calculate hit rate"""
	var weapon = get_equipped_weapon()
	if weapon == null:
		return 0
	
	var weapon_accuracy = 100
	if "accuracy" in weapon:
		weapon_accuracy = weapon.accuracy
	
	# Fire Emblem formula: Weapon Accuracy + (Skill * 2) + (Luck / 2)
	return weapon_accuracy + (skl * 2) + (lck / 2)

func get_avoid() -> int:
	"""Calculate avoid rate including terrain bonuses"""
	# Fire Emblem formula: (Speed * 2) + Luck + terrain bonus
	var unit_speed = get_speed()
	return (unit_speed * 2) + lck + terrain_avoid_bonus

func get_critical_rate() -> int:
	"""Calculate critical hit rate"""
	var weapon = get_equipped_weapon()
	if weapon == null:
		return 0
	
	var weapon_crit = 0
	if "critical" in weapon:
		weapon_crit = weapon.critical
	
	# Fire Emblem formula: Weapon Crit + (Skill / 2)
	return weapon_crit + (skl / 2)

func get_critical_avoid() -> int:
	"""Calculate critical avoid"""
	return lck

func calculate_damage(target: Unit) -> int:
	"""Calculate damage dealt to target"""
	var weapon = get_equipped_weapon()
	if weapon == null:
		return 0
	
	var attack_power = get_attack_power()
	var is_magic = false
	if "is_magic" in weapon:
		is_magic = weapon.is_magic
	
	var target_defense = target.get_resistance() if is_magic else target.get_defense()
	var damage = max(attack_power - target_defense, 0)
	return damage

func calculate_hit_chance(target: Unit) -> int:
	"""Calculate chance to hit target"""
	var hit_rate = get_accuracy()
	var avoid_rate = target.get_avoid()
	return clamp(hit_rate - avoid_rate, 0, 100)

func calculate_critical_chance(target: Unit) -> int:
	"""Calculate chance for critical hit"""
	var crit_rate = get_critical_rate()
	var crit_avoid = target.get_critical_avoid()
	return clamp(crit_rate - crit_avoid, 0, 100)

# --- Final stat getters (gunakan nama variabel yang ada di unit.gd) ---
func get_final_defense() -> int:
	# gunakan variabel 'def' yang biasa dipakai di projectmu
	return def + terrain_def_bonus

func get_final_resistance() -> int:
	# gunakan variabel 'res' yang biasanya ada untuk resistance
	return res + terrain_res_bonus

func get_final_avoid() -> int:
	# jika unit punya variabel avoid, gunakan itu; jika tidak, contoh fallback:
	# fallback sederhana: gunakan speed (spd) + skill (skl) jika tersedia
	var base_avoid := 0
	# asumsi variabel spd dan skl ada (ubah kalau namanya beda)
	if typeof(spd) == TYPE_INT and typeof(skl) == TYPE_INT:
		base_avoid = spd + skl
	elif typeof(avoid) == TYPE_INT:
		base_avoid = avoid
	return base_avoid + terrain_avoid_bonus

func can_double_attack(target: Unit) -> bool:
	"""Check if unit can perform double attack"""
	return (get_speed() - target.get_speed()) >= 4

func can_counter_attack(attacker: Unit) -> bool:
	"""Check if unit can counter attack"""
	var weapon = get_equipped_weapon()
	if weapon == null:
		return false
	
	var our_range = get_attack_range()
	var their_range = attacker.get_attack_range()
	
	# Can counter if ranges are compatible
	return our_range >= their_range or our_range == their_range

func get_weapon_type() -> String:
	"""Get weapon type of equipped weapon"""
	var weapon = get_equipped_weapon()
	if weapon != null and "weapon_type" in weapon:
		return weapon.weapon_type
	return "None"

# === DAMAGE AND STATUS SYSTEM ===

func is_dead() -> bool:
	"""Check if unit is dead"""
	return hp <= 0  # 🔧 FIX: Use hp instead of current_hp

func apply_defend_bonus():
	"""Apply defense bonus from defending"""
	defend_bonus = max_hp / 4  # 25% of max HP as defense bonus
	print("🛡️ %s is defending! Defense +%d" % [unit_name, defend_bonus])
	play_defend()

func remove_defend_bonus():
	"""Remove defense bonus at start of turn"""
	if defend_bonus > 0:
		print("🛡️ %s defense bonus removed" % unit_name)
		defend_bonus = 0

func add_status_effect(effect: String):
	"""Add a status effect"""
	if not effect in status_effects:
		status_effects.append(effect)
		print("✨ %s gains %s status" % [unit_name, effect])

func remove_status_effect(effect: String):
	"""Remove a status effect"""
	if effect in status_effects:
		status_effects.erase(effect)
		print("✨ %s loses %s status" % [unit_name, effect])

func has_status_effect(effect: String) -> bool:
	"""Check if unit has a status effect"""
	return effect in status_effects

# === WEAPON MANAGEMENT ===

func equip_weapon_by_instance(weapon_instance: Resource) -> void:
	"""Equip weapon by instance"""
	for i in range(weapon_inventory.size()):
		if weapon_inventory[i] == weapon_instance:
			equip_weapon(i)
			return
	
	# Fallback to old system
	if weapon_instance in weapon_list:
		equipped_weapon = weapon_instance
		print("⚔️ %s equipped %s" % [unit_name, weapon_instance.name if "name" in weapon_instance else "weapon"])

func add_weapon(weapon: Resource):
	"""Add weapon to inventory"""
	weapon_list.append(weapon)
	if weapon is WeaponResource:
		weapon_inventory.append(weapon)
	
	if get_equipped_weapon() == null:
		if weapon_inventory.size() > 0:
			equipped_index = weapon_inventory.size() - 1
		equipped_weapon = weapon
	print("⚔️ %s obtained %s" % [unit_name, weapon.name if "name" in weapon else "weapon"])

func remove_weapon(weapon: Resource):
	"""Remove weapon from inventory"""
	if weapon in weapon_list:
		weapon_list.erase(weapon)
	
	if weapon in weapon_inventory:
		var index = weapon_inventory.find(weapon)
		weapon_inventory.erase(weapon)
		if equipped_index == index:
			equipped_index = 0 if weapon_inventory.size() > 0 else -1
			equipped_weapon = weapon_inventory[0] if weapon_inventory.size() > 0 else null
		elif equipped_index > index:
			equipped_index -= 1
	
	print("⚔️ %s lost %s" % [unit_name, weapon.name if "name" in weapon else "weapon"])

func get_weapon_effectiveness(target_weapon_type: String) -> float:
	"""Get weapon effectiveness multiplier"""
	var our_type = get_weapon_type()
	
	# Weapon triangle effectiveness
	var effective_against = {
		"Sword": ["Axe"],
		"Axe": ["Lance"],
		"Lance": ["Sword"],
		"Bow": ["Flying"],
		"Magic": ["Armored"]
	}
	
	if effective_against.has(our_type) and target_weapon_type in effective_against[our_type]:
		return 1.5  # 50% damage bonus
	
	return 1.0

# === ITEM MANAGEMENT ===

func add_item(item: Resource) -> void:
	"""Add item to inventory"""
	if item:
		items.append(item)
		if "item_name" in item and "max_uses" in item:
			if not item_uses.has(item.item_name):
				item_uses[item.item_name] = item.max_uses
		print("🎒 %s obtained %s" % [unit_name, item.item_name if "item_name" in item else "item"])

func use_item(item_name: String) -> bool:
	"""Use an item"""
	for item in items:
		if "item_name" in item and item.item_name == item_name:
			var uses_left = item_uses.get(item_name, 0)
			if uses_left <= 0:
				print("⚠ No uses left for %s" % item_name)
				return false
			
			# Apply item effect
			if "heal_amount" in item and item.heal_amount > 0:
				heal(item.heal_amount)
				play_use_item()
				
				# Reduce uses
				item_uses[item_name] -= 1
				
				# Remove if consumable and no uses left
				var is_consumable = true
				if "is_consumable" in item:
					is_consumable = item.is_consumable
				
				if item_uses[item_name] <= 0 and is_consumable:
					items.erase(item)
					item_uses.erase(item_name)
					print("🎒 %s used up" % item_name)
				
				return true
			break
	return false

func get_items() -> Array[Resource]:
	"""Get all items"""
	return items

func get_usable_items() -> Array[Resource]:
	"""Get items that can be used"""
	var usable = []
	for item in items:
		if "item_name" in item:
			var uses_left = item_uses.get(item.item_name, 0)
			if uses_left > 0:
				usable.append(item)
	return usable

# === LEVEL AND EXPERIENCE ===

func gain_experience(exp: int):
	"""Gain experience points"""
	experience_points += exp
	print("✨ %s gains %d EXP! Total: %d" % [unit_name, exp, experience_points])
	
	# Check for level up (simplified - 100 EXP per level)
	var exp_for_next_level = level * 100
	if experience_points >= exp_for_next_level:
		level_up()

func level_up():
	"""Level up the unit"""
	level += 1
	print("🎉 %s leveled up! Level %d" % [unit_name, level])
	
	# Stat growth (simplified random growth)
	var stat_gains = {}
	var stats_to_grow = ["hp", "str", "mag", "skl", "spd", "lck", "def", "res"]
	
	for stat in stats_to_grow:
		if randf() < 0.5:  # 50% chance to grow
			var growth = randi_range(1, 3)
			if stat == "hp":
				max_hp += growth
				hp += growth  # 🔧 FIX: Update hp as well
				current_hp = hp  # Sync current_hp
			else:
				set(stat, get(stat) + growth)
			stat_gains[stat] = growth
	
	print("📊 Stat gains: ", stat_gains)

func get_total_defense() -> int:
	# Dapatkan nilai dasar def dari unit.
	var final_def = def
	# Tambahkan bonus dari aksi defend.
	final_def += defend_bonus
	# Tambahkan bonus dari terrain.
	final_def += terrain_def_bonus
	return final_def

func get_total_resistance() -> int:
	# Dapatkan nilai dasar res dari unit.
	var final_res = res
	# Tambahkan bonus dari aksi defend.
	final_res += defend_bonus
	# Tambahkan bonus dari terrain.
	final_res += terrain_res_bonus
	return final_res

func get_total_avoid() -> int:
	"""Get total avoid including terrain bonus"""
	# Dapatkan nilai dasar avoid dari unit.
	var base_avoid = (spd * 2) + (lck / 2) if "spd" in self and "lck" in self else 0
	# Tambahkan bonus dari terrain.
	var final_avoid = int(base_avoid + terrain_avoid_bonus)
	return final_avoid

# === MOVEMENT TYPE SYSTEM ===

func is_flying_unit() -> bool:
	"""Override this for flying units"""
	return false

func is_cavalry_unit() -> bool:
	"""Override this for cavalry units"""
	return false

func get_movement_type() -> String:
	"""Get unit movement type for terrain calculations"""
	if is_flying_unit():
		return "Flying"
	elif is_cavalry_unit():
		return "Cavalry" 
	else:
		return "Infantry"

# === VISUAL EFFECTS ===

func show_healing_effect(heal_amount: int):
	"""Show visual healing effect"""
	print("💚 %s healed for %d HP!" % [unit_name, heal_amount])
	
	# Create floating text for healing
	if has_method("create_floating_text"):
		create_floating_text("+%d" % heal_amount, Color.GREEN)
	
	# Flash healing color
	if sprite:
		var original_modulate = sprite.modulate
		sprite.modulate = Color.GREEN
		
		var tween = create_tween()
		tween.tween_property(sprite, "modulate", original_modulate, 0.3)

func create_floating_text(text: String, color: Color = Color.WHITE):
	"""Create floating damage/healing text"""
	var floating_label = Label.new()
	floating_label.text = text
	floating_label.add_theme_color_override("font_color", color)
	floating_label.z_index = 100
	
	# Position above unit
	get_parent().add_child(floating_label)
	floating_label.global_position = global_position + Vector2(0, -30)
	
	# Animate floating text
	var tween = create_tween()
	tween.parallel().tween_property(floating_label, "global_position", 
		floating_label.global_position + Vector2(0, -50), 1.0)
	tween.parallel().tween_property(floating_label, "modulate:a", 0.0, 1.0)
	
	await tween.finished
	floating_label.queue_free()

# === UTILITY FUNCTIONS ===

func get_detailed_status() -> Dictionary:
	"""Get detailed status including terrain effects"""
	var status = {
		"name": unit_name,
		"unit_type": unit_type,
		"hp": hp,
		"max_hp": max_hp,
		"str": str,
		"mag": mag,
		"skl": skl,
		"spd": spd,
		"lck": lck,
		"def": def,
		"res": res,
		"mov": mov,
		"total_def": get_total_defense(),
		"total_res": get_total_resistance(),
		"total_avoid": get_total_avoid(),
		"terrain_def_bonus": terrain_def_bonus,
		"terrain_res_bonus": terrain_res_bonus,
		"terrain_avoid_bonus": terrain_avoid_bonus,
		"equipped_weapon": equipped_weapon.name if equipped_weapon else "None",
		"terrain_effects": get_current_terrain_effects()
	}
	return status

func get_combat_stats() -> Dictionary:
	"""Get combat-relevant stats"""
	var weapon = get_equipped_weapon()
	return {
		"Attack": get_attack_power(),
		"Hit": get_accuracy(),
		"Avoid": get_avoid(),
		"Crit": get_critical_rate(),
		"Range": get_attack_range(),
		"Weapon": weapon.name if weapon and "name" in weapon else "None"
	}

func set_weapon_select_menu_active(state: bool):
	"""Set weapon select menu state"""
	weapon_select_menu_active = state

# === POSITIONING UTILITIES ===

func force_align_to_grid():
	"""Force the unit to align perfectly with its current grid position"""
	print("🔧 Force aligning unit to grid: ", get_grid_position())
	var target_pos = Vector2(
		get_grid_position().x * tile_size + (tile_size / 2.0),
		get_grid_position().y * tile_size + (tile_size / 2.0)
	)
	position = target_pos
	auto_position = false
	print("Aligned to position: ", position)

func snap_to_nearest_grid():
	"""Snap unit to the nearest grid position based on current world position"""
	var nearest_grid = Vector2i(
		int(round((position.x - tile_size/2.0) / tile_size)),
		int(round((position.y - tile_size/2.0) / tile_size))
	)
	set_grid_position(nearest_grid)
	force_align_to_grid()
	print("Snapped to grid: ", get_grid_position())

func set_grid_position_immediate(new_grid: Vector2i):
	"""Immediately set grid position with perfect world alignment"""
	print("⚡ Setting immediate grid position: ", new_grid)
	set_grid_position(new_grid)
	auto_position = false
	
	var perfect_world_pos = Vector2(
		new_grid.x * tile_size + (tile_size / 2.0),
		new_grid.y * tile_size + (tile_size / 2.0)
	)
	position = perfect_world_pos
	
	print("  Grid: ", get_grid_position(), " -> World: ", position)

func get_global_rect() -> Rect2:
	return Rect2(global_position - Vector2(32, 32), Vector2(64, 64))

# === DEBUG FUNCTIONS ===

func debug_visual_state():
	"""Debug current visual state"""
	print("\n🎭 VISUAL STATE DEBUG for %s:" % unit_name)
	if sprite:
		print("  Modulate: %s" % sprite.modulate)
		print("  Self Modulate: %s" % sprite.self_modulate)
		print("  Current Animation: %s" % sprite.animation)
		print("  Is Playing: %s" % sprite.is_playing())
		print("  Material: %s" % sprite.material)
		
		# Check for stuck timers
		var stuck_timers = []
		for child in get_children():
			if child is Timer and ("Hurt" in child.name or "Color" in child.name):
				stuck_timers.append(child.name)
		
		if stuck_timers.size() > 0:
			print("  ⚠️ Stuck Timers: %s" % stuck_timers)
		else:
			print("  ✅ No stuck timers")
	else:
		print("  ⚠ No sprite found!")
	print("=== END VISUAL DEBUG ===\n")

func debug_animation_state():
	"""Debug current animation state"""
	print("\n🎭 === ANIMATION DEBUG for %s ===" % unit_name)
	if sprite:
		print("Current animation: %s" % sprite.animation)
		print("Current frame: %d" % sprite.frame)
		print("Is playing: %s" % sprite.is_playing())
		print("Current modulate: %s" % sprite.modulate)
		print("Available animations: %s" % sprite.sprite_frames.get_animation_names())
	else:
		print("⚠ No sprite found!")
	print("=== END ANIMATION DEBUG ===\n")

func debug_position_info():
	"""Print detailed position information for debugging"""
	print("\n📍 === UNIT POSITION DEBUG ===")
	print("Unit: ", unit_name)
	print("Position: ", position)
	print("Grid Position: ", get_grid_position())
	print("Tile Size: ", tile_size)
	print("Auto Position: ", auto_position)
	print("Is Player Controlled: ", is_player_controlled)
	
	var expected_world_pos = Vector2(
		get_grid_position().x * tile_size + (tile_size / 2.0), 
		get_grid_position().y * tile_size + (tile_size / 2.0)
	)
	print("Expected world pos: ", expected_world_pos)
	
	var distance_from_expected = position.distance_to(expected_world_pos)
	print("Distance from expected: ", distance_from_expected)
	
	if distance_from_expected > 1.0:
		print("⚠️ Position is NOT aligned properly!")
	else:
		print("✅ Position is properly aligned!")
	
	print("=== END DEBUG ===\n")

func debug_combat_info():
	"""Print combat information for debugging"""
	print("\n⚔️ === UNIT COMBAT DEBUG ===")
	print("Unit: ", unit_name)
	print("HP: %d/%d" % [hp, max_hp])
	var weapon = get_equipped_weapon()
	print("Equipped Weapon: ", weapon.name if weapon and "name" in weapon else "None")
	print("Attack Power: ", get_attack_power())
	print("Defense: ", get_defense())
	print("Resistance: ", get_resistance())
	print("Accuracy: ", get_accuracy())
	print("Avoid: ", get_avoid())
	print("Critical: ", get_critical_rate())
	print("Attack Range: ", get_attack_range())
	print("Weapon Type: ", get_weapon_type())
	print("Status Effects: ", status_effects)
	print("Defend Bonus: ", defend_bonus)
	print("Has Acted: ", has_acted)
	print("Terrain Effects: ", get_current_terrain_effects())
	print("=== END COMBAT DEBUG ===\n")

func debug_terrain_info():
	"""Print terrain information for debugging"""
	print("\n🏔️ === TERRAIN DEBUG for %s ===" % unit_name)
	print("Current Grid: ", get_grid_position())
	print("Terrain DEF Bonus: ", terrain_def_bonus)
	print("Terrain RES Bonus: ", terrain_res_bonus)
	print("Terrain Avoid Bonus: ", terrain_avoid_bonus)
	print("Terrain Move Cost: ", terrain_move_cost)
	print("Terrain Healing Applied: ", terrain_healing_applied)
	print("Current Terrain Info: ", current_terrain_info)
	print("Current Terrain Effects: ", get_current_terrain_effects())
	print("=== END TERRAIN DEBUG ===\n")

# === CLEANUP FUNCTIONS ===

func _on_hurt_color_timeout():
	"""Guaranteed color restoration after hurt animation"""
	print("🎨 Restoring color for: %s" % unit_name)
	
	if sprite:
		sprite.modulate = Color.WHITE  # Force back to normal
		print("  Color restored to white")
	
	# Ensure idle animation
	if sprite and sprite.animation != "Death":
		play_idle()

func _on_death_delay_timeout():
	"""Play death animation after hurt animation completes"""
	if hp <= 0:
		play_death()

func force_restore_normal_appearance():
	"""Emergency function to restore unit to normal appearance"""
	if sprite:
		sprite.modulate = Color.WHITE
		if sprite.animation != "Death":
			play_idle()
	print("🔧 Force restored normal appearance for: %s" % unit_name)

func emergency_fix_appearance():
	"""Emergency function to fix stuck red appearance"""
	print("🚨 Emergency appearance fix for: %s" % unit_name)
	force_restore_normal_appearance()
	
	# Remove any stuck timers
	if has_node("HurtColorTimer"):
		$HurtColorTimer.queue_free()
	if has_node("DeathDelayTimer"):
		$DeathDelayTimer.queue_free()
	
	# Recreate timers fresh
	var hurt_timer = Timer.new()
	hurt_timer.name = "HurtColorTimer"
	hurt_timer.one_shot = true
	add_child(hurt_timer)
	
	var death_timer = Timer.new() 
	death_timer.name = "DeathDelayTimer"
	death_timer.one_shot = true
	add_child(death_timer)
	
	print("✅ Emergency fix complete")

func play_death():
	"""Play death animation"""
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("Death"):
		sprite.play("Death")
		print("🎭 Playing: Death")
	else:
		# Fade out if no death animation
		var tween = create_tween()
		tween.tween_property(sprite, "modulate:a", 0.0, 1.0)

func _on_use_item_timer_timeout():
	# Ketika timer habis, unit kembali ke animasi idle
	play_idle()

# Di dalam unit.gd
func move_along_path(path: Array):
	if is_moving: return
	
	is_moving = true
	
	for i in range(1, path.size()):
		var next_grid = path[i]
		await move_one_step_perfect(next_grid, gridmap)
		await get_tree().create_timer(0.15).timeout
	
	is_moving = false
	play_idle()

func mark_as_acted():
	has_acted = true
	emit_signal("action_finished")

func end_defend():
	if is_defending:
		defense -= defend_bonus
		res -= defend_bonus
		is_defending = false
		print(unit_name, " defend ended. Stats back to normal.")

func start_defend():
	if not is_defending:
		is_defending = true
		defend_bonus = DEFEND_BONUS_VALUE
		print("🛡️ %s is now defending! Defense and Resistance increased by %d." % [unit_name, defend_bonus])
		play_defend()
		emit_signal("stats_changed", self)

# Fungsi yang dipanggil di awal giliran berikutnya
func reset_for_new_turn():
	has_acted = false
	has_moved = false
	if is_defending:
		is_defending = false
		defend_bonus = 0
		print("%s stopped defending and stats reverted." % unit_name)
		emit_signal("stats_changed", self)
