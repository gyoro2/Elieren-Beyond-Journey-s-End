# File: BattleForecastUI.gd
extends Control
class_name BattleForecastUI

# --- Attacker Panel (Kiri) ---
@onready var attacker_panel = $MainHBox/AttackerPanel
@onready var attacker_background = $MainHBox/AttackerPanel/AttackerBackground
@onready var attacker_name_label = $MainHBox/AttackerPanel/AttackerVBox/NameLabel
@onready var attacker_hp_label = $MainHBox/AttackerPanel/AttackerVBox/HPLabel
@onready var attacker_damage_label = $MainHBox/AttackerPanel/AttackerVBox/DamageLabel
@onready var attacker_hit_label = $MainHBox/AttackerPanel/AttackerVBox/HitLabel

# --- Defender Panel (Kanan) ---
@onready var defender_panel = $MainHBox/DefenderPanel
@onready var defender_background = $MainHBox/DefenderPanel/DefenderBackground
@onready var defender_name_label = $MainHBox/DefenderPanel/DefenderVBox/NameLabel
@onready var defender_hp_label = $MainHBox/DefenderPanel/DefenderVBox/HPLabel
@onready var defender_damage_label = $MainHBox/DefenderPanel/DefenderVBox/DamageLabel
@onready var defender_hit_label = $MainHBox/DefenderPanel/DefenderVBox/HitLabel

func _ready():
	hide()

func show_forecast(forecast_data: Dictionary):
	var attacker_unit = forecast_data.attacker_unit
	var defender_unit = forecast_data.defender_unit

	# --- Atur Posisi Panel UI ---
	var screen_size = get_viewport().get_visible_rect().size
	self.position = Vector2(screen_size.x - self.size.x - 20, 20)

	# --- Atur Warna Panel ---
	if attacker_unit.is_player_controlled:
		attacker_background.color = Color.BLUE
		defender_background.color = Color.RED
	else:
		attacker_background.color = Color.RED
		defender_background.color = Color.BLUE

	# --- Isi Data Penyerang ---
	attacker_name_label.text = str(attacker_unit.unit_name)
	attacker_hp_label.text = "HP: %d/%d" % [attacker_unit.hp, attacker_unit.max_hp]
	attacker_damage_label.text = "Dmg: %s" % forecast_data.attacker_damage
	attacker_hit_label.text = "Hit: %s%%" % forecast_data.attacker_hit

	# --- Isi Data Bertahan ---
	defender_name_label.text = str(defender_unit.unit_name)
	defender_hp_label.text = "HP: %d/%d" % [defender_unit.hp, defender_unit.max_hp]

	if forecast_data.can_counter:
		defender_damage_label.text = "Dmg: %s" % forecast_data.defender_damage
		defender_hit_label.text = "Hit: %s%%" % forecast_data.defender_hit
	else:
		defender_damage_label.text = "Dmg: --"
		defender_hit_label.text = "Hit: --"

	show()

func hide_forecast():
	hide()
