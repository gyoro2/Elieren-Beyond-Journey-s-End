extends Resource
class_name WeaponResource

@export var weapon_type: String = "Sword"
@export var name: String = "Unnamed Weapon"
@export var power: int = 0
@export var accuracy: int = 100
@export var is_magic: bool = false
@export var weight: int = 0
@export var range: int = 1  # ✅ Properti ini wajib agar bisa akses range di unit
