# File: MissionPanel.gd

extends Control

@onready var objective_label = $VBoxContainer/ObjectiveLabel
@onready var description_label = $VBoxContainer/DescriptionLabel
@onready var condition_label = $VBoxContainer/ConditionLabel
@onready var background_panel = $ColorRect

var panel_padding = Vector2(15, 10)

func show_mission_info(objective: String, description: String, condition: String):
	objective_label.text = "Objective: " + objective 
	description_label.text = description 
	condition_label.text = condition 
	
	# Panggil resize_panel() secara langsung, hanya sekali
	resize_panel()
	
	visible = true 

func hide_panel():
	visible = false 

# FUNGSI resize_panel() yang sudah disederhanakan
func resize_panel():
	var content_size = $VBoxContainer.get_combined_minimum_size()
	
	# Mengubah ukuran panel secara dinamis
	custom_minimum_size = content_size + panel_padding
	
	if background_panel:
		background_panel.custom_minimum_size = custom_minimum_size
	
	$VBoxContainer.position = panel_padding / 2
