extends Node2D
class_name TerrainManager

#@onready var gridmap = $GridMap
@onready var main_gridmap: TileMap
@onready var terrain_gridmap: TileMap
var gridmap: TileMap
const DEFAULT_TERRAIN: Dictionary = terrain_effects[TerrainType.GRASS]
# Terrain types dengan effects dan properties
enum TerrainType {
	GRASS = 2,
	FOREST = 3,   # Pohon - defense bonus
	MOUNTAIN = 4, # Gunung - avoid bonus
	WATER = 5,    # Air - tidak bisa dilewati
	WALL = 6,     # Tembok - tidak bisa dilewati
	FORT = 7,     # Benteng - defense bonus besar + healing
	DESERT = 8,   # Gurun - movement penalty
	BRIDGE = 9,    # Jembatan - bisa dilewati di atas air
	FLOOR = 10
}

# Database efek terrain
const terrain_effects: Dictionary = {
	TerrainType.GRASS: {
		"name": "Grass",
		"passable": true,
		"movement_cost": 1,
		"def_bonus": 0,
		"res_bonus": 0,
		"avoid_bonus": 0,
		"healing": 0,
		"description": "Just plain grass. Offers no special advantages."
	},
	TerrainType.FOREST: {
		"name": "Forest",
		"passable": true,
		"movement_cost": 1,
		"def_bonus": 1,
		"res_bonus": 1,
		"avoid_bonus": 20,
		"healing": 0,
		"description": "Thick trees offer cover, granting DEF, RES, and better evasion."
	},
	TerrainType.MOUNTAIN: {
		"name": "Mountain",
		"passable": false,
		"movement_cost": 99,
		"def_bonus": 0,
		"res_bonus": 0,  
		"avoid_bonus": 0,
		"healing": 0,
		"description": "Steep rocky cliffs. Impassable to most units."
	},
	TerrainType.WATER: {
		"name": "Water",
		"passable": false,
		"movement_cost": 99,
		"def_bonus": 0,
		"res_bonus": 0,
		"avoid_bonus": 0,
		"healing": 0,
		"description": "Deep waters. Cannot be crossed without special abilities."
	},
	TerrainType.WALL: {
		"name": "Wall",
		"passable": false,
		"movement_cost": 99,
		"def_bonus": 0,
		"res_bonus": 0,
		"avoid_bonus": 0,
		"healing": 0,
		"description": "Solid stone wall. Blocks movement entirely."
	},
	TerrainType.FORT: {
		"name": "Fort",
		"passable": true,
		"movement_cost": 1,
		"def_bonus": 2,
		"res_bonus": 2,
		"avoid_bonus": 10,
		"healing": 20,
		"description": "A stronghold offering great defense, resistance, and healing."
	},
	TerrainType.DESERT: {
		"name": "Desert",
		"passable": true,
		"movement_cost": 2,
		"def_bonus": 0,
		"res_bonus": 0,
		"avoid_bonus": 0,
		"healing": 0,
		"description": "Hot sands slow movement and offer no defensive benefits."
	},
	TerrainType.BRIDGE: {
		"name": "Bridge",
		"passable": true,
		"movement_cost": 1,
		"def_bonus": 0,
		"res_bonus": 0,
		"avoid_bonus": 0,
		"healing": 0,
		"description": "A wooden or stone bridge that allows crossing over water."
	},
	TerrainType.FLOOR: {
		"name": "Floor",
		"passable": true,
		"movement_cost": 1,
		"def_bonus": 0,
		"res_bonus": 0,
		"avoid_bonus": 0,
		"healing": 0,
		"description": "A sturdy stone floor. Offers no special benefits."
	}
}

func _ready():
	var parent = get_parent()
	if parent.has_node("Gridmap"):
		main_gridmap = parent.get_node("Gridmap")
	if parent.has_node("TerrainGridmap"):
		terrain_gridmap = parent.get_node("TerrainGridmap")
	print("🗺️ TerrainManager initialized")

func get_terrain_at_position(grid_pos: Vector2i) -> TerrainType:
	var cell_source_id = gridmap.get_cell_source_id(0, grid_pos)
	match cell_source_id:
		2: return TerrainType.GRASS
		3: return TerrainType.FOREST
		4: return TerrainType.MOUNTAIN
		5: return TerrainType.WATER
		6: return TerrainType.WALL
		7: return TerrainType.FORT
		8: return TerrainType.DESERT
		9: return TerrainType.BRIDGE
		10: return TerrainType.FLOOR
		_: return TerrainType.GRASS

func is_passable(grid_pos: Vector2i) -> bool:
	return get_terrain_info(grid_pos).get("passable", true)

func get_movement_cost(grid_pos: Vector2i) -> int:
	return get_terrain_info(grid_pos).get("movement_cost", 1)

# Di dalam TerrainManager.gd
# Di dalam TerrainManager.gd

func get_terrain_info(grid_pos: Vector2i) -> Dictionary:
	if not gridmap:
		print("❌ ERROR: Gridmap not assigned in TerrainManager!")
		return DEFAULT_TERRAIN
	
	var info = {}
	
	# Perbaikan: Menggunakan 'get_used_cell_data_by_id'
	# Metode ini lebih efektif untuk menemukan data di layer yang digambar.
	var tile_data = gridmap.get_cell_tile_data(0, grid_pos)
	
	if not tile_data:
		return DEFAULT_TERRAIN

	# Perbaikan: Menggunakan 'get_custom_data' Godot 4 dengan nama layer
	var terrain_type_name = tile_data.get_custom_data("terrain_type")
	
	# Ambil data dari 'terrain_effects'
	var terrain_id = -1
	for id in terrain_effects.keys():
		if terrain_effects[id]["name"].to_lower() == terrain_type_name.to_lower():
			terrain_id = id
			break

	if terrain_id != -1:
		info = terrain_effects[terrain_id].duplicate()
	else:
		info = DEFAULT_TERRAIN.duplicate()
	
	# Timpa properti 'passable' dengan nilai dari tileset
	var passable_from_tileset = tile_data.get_custom_data("passable")
	if passable_from_tileset != null:
		info.passable = passable_from_tileset
	
	return info

func apply_terrain_effects_to_unit(unit: Node, tile_pos: Vector2i) -> void:
	if not unit or not unit.has_method("apply_terrain_effect"):
		return
	var terrain_info = get_terrain_info(tile_pos)
	unit.apply_terrain_effect(terrain_info)

func _apply_legacy_terrain_effects(unit: Node, terrain_info: Dictionary):
	if "terrain_def_bonus" in unit:
		unit.terrain_def_bonus = terrain_info.def_bonus
	else:
		unit.set("terrain_def_bonus", terrain_info.def_bonus)

	if "terrain_res_bonus" in unit:
		unit.terrain_res_bonus = terrain_info.res_bonus
	else:
		unit.set("terrain_res_bonus", terrain_info.res_bonus)

	if "terrain_avoid_bonus" in unit:
		unit.terrain_avoid_bonus = terrain_info.avoid_bonus
	else:
		unit.set("terrain_avoid_bonus", terrain_info.avoid_bonus)

	print("🌿 Applied terrain effects to %s at %s -> DEF+%d, RES+%d, AVOID+%d" % [
		unit.unit_name if "unit_name" in unit else unit.name,
		unit.grid_position if "grid_position" in unit else "unknown",
		terrain_info.def_bonus,
		terrain_info.res_bonus,
		terrain_info.avoid_bonus
	])
	
	if terrain_info.healing > 0:
		apply_terrain_healing(unit, terrain_info.healing)

func apply_terrain_healing(unit: Node, healing_percent: int):
	if not "hp" in unit or not "max_hp" in unit:
		if not "current_hp" in unit or not "max_hp" in unit:
			return
	
	var current_hp_prop = "hp" if "hp" in unit else "current_hp"
	var heal_amount = int(unit.max_hp * healing_percent / 100.0)
	var old_hp = unit.get(current_hp_prop)
	var new_hp = min(unit.get(current_hp_prop) + heal_amount, unit.max_hp)
	unit.set(current_hp_prop, new_hp)
	
	if new_hp > old_hp:
		print("💚 %s healed %d HP from terrain (%d/%d)" % [
			unit.unit_name if "unit_name" in unit else unit.name, 
			new_hp - old_hp,
			new_hp,
			unit.max_hp
		])
		
		if unit.has_method("show_healing_effect"):
			unit.show_healing_effect(new_hp - old_hp)

func get_pathfinding_weight(grid_pos: Vector2i) -> float:
	if not is_passable(grid_pos):
		return 999.0
	return float(get_movement_cost(grid_pos))

func show_terrain_info_ui(grid_pos: Vector2i) -> String:
	var t = get_terrain_info(grid_pos)
	if t.is_empty():
		return "Unknown"
	var text = "%s\n" % t["name"]
	if t["def_bonus"] > 0:
		text += "+%d DEF " % t["def_bonus"]
	if t["res_bonus"] > 0:
		text += "+%d RES " % t["res_bonus"]
	if t["avoid_bonus"] != 0:
		text += "%+d%% Avoid " % t["avoid_bonus"]
	if t["healing"] > 0:
		text += "Heal %d%% " % t["healing"]
	if t["movement_cost"] > 1:
		text += "Move Cost: %d " % t["movement_cost"]
	text += "\n" + t["description"]
	return text.strip_edges()

func set_terrain_at_position(grid_pos: Vector2i, terrain_type: TerrainType):
	if not terrain_gridmap:
		print("❌ No terrain gridmap found")
		return
	terrain_gridmap.set_cell(0, grid_pos, int(terrain_type), Vector2i(0, 0))
	print("🗺️ Set terrain at %s to %s" % [grid_pos, terrain_effects[terrain_type]["name"]])

func create_forest_cluster(center: Vector2i, radius: int = 2):
	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			var pos = center + Vector2i(x, y)
			var distance = abs(x) + abs(y)
			if distance <= radius and randf() > 0.3:
				set_terrain_at_position(pos, TerrainType.FOREST)

func create_wall_line(start: Vector2i, end: Vector2i):
	var diff = end - start
	var steps = max(abs(diff.x), abs(diff.y))
	for i in range(steps + 1):
		var t = float(i) / float(steps) if steps > 0 else 0.0
		var pos = Vector2i(
			start.x + int(diff.x * t),
			start.y + int(diff.y * t)
		)
		set_terrain_at_position(pos, TerrainType.WALL)

func create_water_area(top_left: Vector2i, size: Vector2i):
	for x in range(size.x):
		for y in range(size.y):
			var pos = top_left + Vector2i(x, y)
			set_terrain_at_position(pos, TerrainType.WATER)

func setup_test_terrain():
	print("🌍 Setting up test terrain...")
	create_forest_cluster(Vector2i(5, 3), 2)
	create_forest_cluster(Vector2i(10, 8), 1)
	create_wall_line(Vector2i(0, 5), Vector2i(3, 5))
	create_wall_line(Vector2i(8, 2), Vector2i(8, 4))
	create_water_area(Vector2i(12, 6), Vector2i(3, 2))
	set_terrain_at_position(Vector2i(2, 8), TerrainType.FORT)
	set_terrain_at_position(Vector2i(15, 3), TerrainType.FORT)
	print("✅ Test terrain setup complete!")
