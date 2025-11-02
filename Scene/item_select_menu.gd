# item_select_menu.gd (for CanvasLayer)
extends CanvasLayer

signal item_used(item_name: String)

@onready var item_button_scene := preload("res://Source/Scene/ItemButton.tscn")
@onready var button_container := $MenuPanel/VBoxContainer
@onready var menu_panel := $MenuPanel

var unit_ref: Unit = null

func _ready():
	# Hide menu initially
	visible = false

func show_items(unit: Unit, menu_position: Vector2):
	unit_ref = unit
	
	# Clear old buttons
	for child in button_container.get_children():
		child.queue_free()
	
	# Wait a frame for buttons to be removed
	await get_tree().process_frame
	
	# Add new buttons for each item
	if unit.items.size() == 0:
		var no_items_label = Label.new()
		no_items_label.text = "No items available"
		button_container.add_child(no_items_label)
	else:
		for item in unit.items:
			var button = item_button_scene.instantiate()
			var uses = unit.item_uses.get(item.item_name, 0)
			button.text = "%s (%d)" % [item.item_name, uses]
			button.pressed.connect(_on_item_button_pressed.bind(item))
			button_container.add_child(button)
	
	# Position and show the menu (CanvasLayer uses different positioning)
	menu_panel.position = menu_position
	visible = true

func _on_item_button_pressed(item):
	print("Item button pressed: ", item.item_name)
	if unit_ref and unit_ref.use_item(item.item_name):
		emit_signal("item_used", item.item_name)
	hide_menu()

func hide_menu():
	visible = false
	unit_ref = null

func _input(event):
	# Close menu if clicked outside
	if visible and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var mouse_pos = get_viewport().get_mouse_position()
			var menu_rect = Rect2(menu_panel.position, menu_panel.size)
			if not menu_rect.has_point(mouse_pos):
				hide_menu()
