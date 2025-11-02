# ItemResource.gd
extends Resource
class_name ItemResource

@export var item_name: String
@export var description: String
@export var heal_amount: int = 10
@export var max_uses: int = 3  # Bisa dipakai berapa kali
@export var is_consumable: bool = true  # Jika habis dipakai
