extends Node
class_name AIController

@export var max_depth: int = 3
var game_scene

var node_count = 0
var computation_time = 0.0

# BOBOT HEURISTIK YANG DISESUAIKAN ULANG UNTUK MEMPRIORITASKAN KELANGSUNGAN HIDUP
const HEURISTIC_WEIGHTS = {
	"hp_ai": 3.0,      # Prioritas HP AI sangat tinggi
	"hp_player": -1.5, # Menjaga agresivitas, tapi lebih seimbang
	"distance": -2.0,
	"allies_nearby": 0.8,
	"attack_type": 0.4,
	"damage_type": -0.3,
	"item": 0.3,
	"kill_chance": 2.5,
	"counter_risk": -0.6
}

# DI DALAM AIController.gd

# Ganti fungsi ini dengan versi yang sudah diperbaiki
func find_best_move_for_unit(ai_unit: Unit, all_player_units: Array, all_enemy_units: Array, algorithm: String = "Minimax") -> Dictionary:
	var best_score = -INF
	var best_action = {"type": "wait"}
	
	var start_time = Time.get_ticks_msec()
	node_count = 0
	
	print("\n--- AI Menganalisis untuk %s (Algoritma: %s) ---" % [ai_unit.unit_name, algorithm])
	
	if not game_scene:
		print("ERROR: game_scene tidak terhubung!")
		return best_action

	var possible_actions = _generate_possible_actions(ai_unit, all_player_units, all_enemy_units)
	
	for action in possible_actions:
		var simulated_state = _apply_action_to_state_from_real_unit(ai_unit, action, all_player_units, all_enemy_units)
		
		var score = 0.0
		
		# PENTING: Gunakan variabel 'algorithm' untuk memanggil fungsi yang benar
		match algorithm:
			"Minimax":
				score = _minimax(simulated_state, max_depth - 1, false)
			"Minimax Approximation":
				score = _minimax_approximation(simulated_state, max_depth - 1, false)
			"Alpha-Beta Pruning":
				score = _alpha_beta_pruning(simulated_state, max_depth - 1, -INF, INF, false)
			_:
				print("PERINGATAN: Algoritma '%s' tidak dikenali. Menggunakan Minimax." % algorithm)
				score = _minimax(simulated_state, max_depth - 1, false)
		
		# ... (Sisa kode untuk evaluasi skor dan penentuan aksi terbaik tetap sama)
		var closest_dist_current = INF
		if not all_player_units.is_empty():
			for p_unit in all_player_units:
				closest_dist_current = min(closest_dist_current, ai_unit.grid_position.distance_to(p_unit.grid_position))
		
		if (action.type == "wait" or action.type == "defend") and closest_dist_current > ai_unit.get_attack_range():
			score -= 100.0
		
		if action.type == "move_only" or action.type == "move_attack":
			var closest_dist_after_move = INF
			if not all_player_units.is_empty():
				for p_unit in all_player_units:
					closest_dist_after_move = min(closest_dist_after_move, action.move_to.distance_to(p_unit.grid_position))
			
			var dist_diff = closest_dist_current - closest_dist_after_move
			if dist_diff > 0:
				score += dist_diff * 50.0
		
		if action.type == "move_attack":
			score += 50.0
		
		if action.type == "heal":
			if ai_unit.hp < ai_unit.max_hp * 0.5:
				score += 200.0
			else:
				score -= 100.0

		print("  Aksi dievaluasi: %s -> Skor: %.2f" % [action, score])
		
		if score > best_score:
			best_score = score
			best_action = action

	var end_time = Time.get_ticks_msec()
	computation_time = (end_time - start_time)

	print("Jumlah node dikunjungi: ", node_count)
	print("Waktu komputasi: %d ms" % computation_time)
			
	print("--- Aksi Terbaik untuk %s Ditemukan: %s (Skor: %.2f) ---" % [ai_unit.unit_name, best_action.type, best_score])
	return best_action

# --- Semua fungsi lainnya tetap sama ---
func _minimax(state: Dictionary, depth: int, is_maximizing_player: bool) -> float:
	node_count += 1
	
	if depth == 0 or state.player_units.is_empty() or state.enemy_units.is_empty():
		return _evaluate_state(state)

	if is_maximizing_player:
		var max_eval = -INF
		var units_to_act = state.enemy_units
		
		# Jika tidak ada unit yang bisa beraksi, panggil evaluasi
		if units_to_act.is_empty():
			return _evaluate_state(state)
		
		# Pilih unit yang akan beraksi (misalnya, unit pertama di array)
		var acting_unit_data = units_to_act.pop_front()
		
		var possible_actions = _generate_possible_actions_for_state(acting_unit_data, state.player_units, units_to_act)
		
		for action in possible_actions:
			var simulated_state = _apply_action_to_state(acting_unit_data, action, state.player_units, units_to_act)
			var eval = _minimax(simulated_state, depth - 1, false) # Ganti giliran ke pemain
			max_eval = max(max_eval, eval)
		
		return max_eval
	else:
		var min_eval = INF
		var units_to_act = state.player_units

		if units_to_act.is_empty():
			return _evaluate_state(state)

		var acting_unit_data = units_to_act.pop_front()

		var possible_actions = _generate_possible_actions_for_state(acting_unit_data, units_to_act, state.enemy_units)

		for action in possible_actions:
			var simulated_state = _apply_action_to_state(acting_unit_data, action, units_to_act, state.enemy_units)
			var eval = _minimax(simulated_state, depth - 1, true) # Ganti giliran ke AI
			min_eval = min(min_eval, eval)

		return min_eval

func _minimax_approximation(state: Dictionary, depth: int, is_maximizing_player: bool) -> float:
	node_count += 1

	if depth == 0 or state.player_units.is_empty() or state.enemy_units.is_empty():
		return _evaluate_state(state)

	var scores = []
	var units_to_act = []
	
	if is_maximizing_player:
		units_to_act = state.enemy_units
	else:
		units_to_act = state.player_units
	
	if units_to_act.is_empty():
		return _evaluate_state(state)

	var acting_unit_data = units_to_act.pop_front()
	var possible_actions = _generate_possible_actions_for_state(acting_unit_data, state.player_units, units_to_act)
	
	for action in possible_actions:
		var simulated_state
		if is_maximizing_player:
			simulated_state = _apply_action_to_state(acting_unit_data, action, state.player_units, units_to_act)
		else:
			simulated_state = _apply_action_to_state(acting_unit_data, action, units_to_act, state.enemy_units)
		
		var score = _minimax_approximation(simulated_state, depth - 1, not is_maximizing_player)
		scores.append(score)
	
	if scores.is_empty():
		return _evaluate_state(state)

	var p = 2.0  # Anda bisa mengatur nilai p di sini (p > 0)
	var sum_of_powers = 0.0
	for score in scores:
		sum_of_powers += pow(score, p)
	
	var mean = pow(sum_of_powers / float(scores.size()), 1.0 / p)
	
	return mean

func _alpha_beta_pruning(state: Dictionary, depth: int, alpha: float, beta: float, is_maximizing_player: bool) -> float:
	node_count += 1

	if depth == 0 or state.player_units.is_empty() or state.enemy_units.is_empty():
		return _evaluate_state(state)
	
	if is_maximizing_player:
		var max_eval = -INF
		var units_to_act = state.enemy_units
		
		if units_to_act.is_empty():
			return _evaluate_state(state)
		
		var acting_unit_data = units_to_act.pop_front()

		var possible_actions = _generate_possible_actions_for_state(acting_unit_data, state.player_units, units_to_act)

		for action in possible_actions:
			var simulated_state = _apply_action_to_state(acting_unit_data, action, state.player_units, units_to_act)
			var eval = _alpha_beta_pruning(simulated_state, depth - 1, alpha, beta, false)
			max_eval = max(max_eval, eval)
			alpha = max(alpha, eval)
			if beta <= alpha:
				break # Beta cut-off
		return max_eval
	else:
		var min_eval = INF
		var units_to_act = state.player_units

		if units_to_act.is_empty():
			return _evaluate_state(state)

		var acting_unit_data = units_to_act.pop_front()

		var possible_actions = _generate_possible_actions_for_state(acting_unit_data, units_to_act, state.enemy_units)
		
		for action in possible_actions:
			var simulated_state = _apply_action_to_state(acting_unit_data, action, units_to_act, state.enemy_units)
			var eval = _alpha_beta_pruning(simulated_state, depth - 1, alpha, beta, true)
			min_eval = min(min_eval, eval)
			beta = min(beta, eval)
			if beta <= alpha:
				break # Alpha cut-off
		return min_eval

func _evaluate_state(state: Dictionary) -> float:
	var score = 0.0
	
	var all_player_units = state.player_units
	var all_enemy_units = state.enemy_units
	
	for ai_unit_data in all_enemy_units:
		if not ai_unit_data.has("unit_type") or not ai_unit_data.has("grid_position"):
			continue

		score += HEURISTIC_WEIGHTS.hp_ai * ai_unit_data.hp

		var closest_distance = INF
		if not all_player_units.is_empty():
			for player_unit_data in all_player_units:
				if not player_unit_data.has("grid_position"):
					continue
				var dist = ai_unit_data.grid_position.distance_to(player_unit_data.grid_position)
				closest_distance = min(closest_distance, dist)
		
		if closest_distance != INF:
			score += HEURISTIC_WEIGHTS.distance * closest_distance

		var hp_threshold = 0
		match ai_unit_data.unit_type:
			"Skeleton", "Lich": hp_threshold = 6
			"Demon": hp_threshold = 7

		if ai_unit_data.hp <= hp_threshold:
			if ai_unit_data.get("action_type") == "move_attack":
				score += HEURISTIC_WEIGHTS.counter_risk * 5.0
			elif ai_unit_data.get("action_type") == "heal":
				score += HEURISTIC_WEIGHTS.item * 10.0
			
	for player_unit_data in all_player_units:
		score += HEURISTIC_WEIGHTS.hp_player * player_unit_data.hp

	var final_player_hp = 0.0
	for p_data in all_player_units:
		final_player_hp += p_data.hp
	
	var damage_dealt = 0.0
	var initial_player_hp = 0.0
	
	if damage_dealt > 0:
		score += HEURISTIC_WEIGHTS.kill_chance * damage_dealt

	return score

func _calculate_damage_simulated_for_state(attacker_data: Dictionary, defender_data: Dictionary) -> int:
	var weapon = attacker_data.equipped_weapon
	if not weapon:
		return 0
	
	var damage = 0
	if 'is_magic' in weapon and weapon.is_magic:
		damage = weapon.power + attacker_data.mag - defender_data.res
	else:
		damage = weapon.power + attacker_data.str - defender_data.def
	
	return max(damage, 0)

func _generate_possible_actions(unit: Unit, players: Array, enemies: Array) -> Array:
	var actions = []
	var start_pos = unit.grid_position
	
	actions.append({"type": "wait"})
	actions.append({"type": "defend"})
	
	if unit.items.size() > 0:
		actions.append({"type": "heal"})
	
	if unit.unit_type == "Lich" and unit.is_in_safe_position and unit.ally_count < 3 and unit.has_method("get_turn_since_summon") and unit.get_turn_since_summon() >= 7: 
		actions.append({"type": "summon_skeleton"})
	
	var reachable_tiles = game_scene.get_reachable_tiles(unit)
	
	# Perbaikan: Saring petak yang sudah ditempati sebelum membuat aksi
	var valid_move_tiles = []
	for tile in reachable_tiles:
		# Periksa apakah petak tujuan sudah ditempati
		if not game_scene.is_tile_occupied_by_unit(tile):
			valid_move_tiles.append(tile)
	
	for move_pos in valid_move_tiles:
		var has_attacked = false
		for player_unit in players:
			var dist = abs(move_pos.x - player_unit.grid_position.x) + abs(move_pos.y - player_unit.grid_position.y)
			if dist <= unit.get_attack_range():
				actions.append({"type": "move_attack", "move_to": move_pos, "attack_target": player_unit})
				has_attacked = true
		
		if not has_attacked:
			actions.append({"type": "move_only", "move_to": move_pos})
	
	return actions

func _generate_possible_actions_for_state(unit_data: Dictionary, players: Array, enemies: Array) -> Array:
	var actions = []
	var unit_weapon_range = 1
	if 'equipped_weapon' in unit_data and 'range' in unit_data.equipped_weapon:
		unit_weapon_range = unit_data.equipped_weapon.range
	
	actions.append({"type": "wait"})
	actions.append({"type": "defend"})
	
	if unit_data.has("items") and not unit_data.items.is_empty():
		actions.append({"type": "heal"})

	var reachable_tiles = game_scene.get_reachable_tiles(unit_data)
	for move_pos in reachable_tiles:
		# Perbaikan: Tambahkan pengecekan apakah petak tujuan ditempati
		if not game_scene.is_tile_occupied_by_unit(move_pos):
			var can_attack_from_pos = false
			for player_unit_data in players:
				var dist = abs(move_pos.x - player_unit_data.grid_position.x) + abs(move_pos.y - player_unit_data.grid_position.y)
				if dist <= unit_weapon_range:
					actions.append({"type": "move_attack", "move_to": move_pos, "attack_target": player_unit_data})
					can_attack_from_pos = true
			
			if not can_attack_from_pos:
				actions.append({"type": "move_only", "move_to": move_pos})
	
	return actions
	
func _apply_action_to_state_from_real_unit(unit: Unit, action: Dictionary, players: Array, enemies: Array) -> Dictionary:
	var new_players = []
	for p in players:
		new_players.append({
			"hp": p.hp,
			"def": p.get_defense(),
			"res": p.get_resistance(),
			"grid_position": p.get_grid_position(),
			"unit_name": p.get_display_name()
		})
	
	var new_enemies = []
	for e in enemies:
		new_enemies.append({
			"hp": e.hp,
			"def": e.get_defense(),
			"res": e.get_resistance(),
			"grid_position": e.get_grid_position(),
			"unit_name": e.get_display_name(),
			"equipped_weapon": e.equipped_weapon,
			"items": e.items,
			"unit_type": e.unit_type
		})
	
	if action.type == "move_attack":
		var target_unit = action.attack_target
		var target_index = players.find(target_unit)
		if target_index != -1:
			var damage = game_scene._calculate_damage_simulated(unit, target_unit)
			new_players[target_index].hp -= damage
			new_players[target_index].hp = max(0, new_players[target_index].hp)
	elif action.type == "heal":
		var unit_index = enemies.find(unit)
		if unit_index != -1:
			var heal_amount = 10
			new_enemies[unit_index].hp = min(new_enemies[unit_index].hp + heal_amount, unit.max_hp)

	return {"player_units": new_players, "enemy_units": new_enemies}

func _apply_action_to_state(unit_data: Dictionary, action: Dictionary, players: Array, enemies: Array) -> Dictionary:
	var new_players = []
	for p_data in players: new_players.append(p_data.duplicate())
	
	var new_enemies = []
	for e_data in enemies: new_enemies.append(e_data.duplicate())
	
	if action.type == "move_attack":
		var target_unit_data = action.attack_target
		var target_index = -1
		for i in range(new_players.size()):
			if new_players[i].unit_name == target_unit_data.unit_name:
				target_index = i
				break
		
		if target_index != -1:
			var attacker_weapon = unit_data.equipped_weapon
			var damage = 0
			if 'is_magic' in attacker_weapon and attacker_weapon.is_magic:
				damage = attacker_weapon.power + unit_data.mag - target_unit_data.res
			else:
				damage = attacker_weapon.power + unit_data.str - target_unit_data.def
			damage = max(damage, 0)
			
			new_players[target_index].hp -= damage
			new_players[target_index].hp = max(0, new_players[target_index].hp)

	return {"player_units": new_players, "enemy_units": new_enemies}
