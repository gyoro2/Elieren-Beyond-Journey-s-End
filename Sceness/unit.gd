extends CharacterBody2D

@export var unit_name: String = "Default Unit"
@export var max_hp: int = 30
@export var current_hp: int = 30
@export var is_enemy: bool = false
@export var unit_icon: Texture

func _ready():
	current_hp = max_hp
	$Sprite2D.texture = unit_icon
