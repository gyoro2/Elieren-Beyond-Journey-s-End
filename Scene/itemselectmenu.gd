extends CanvasLayer

signal item_used(item)

@onready var item_button_scene := preload("res://Source/Scene/ItemButton.tscn")
@onready var button_container := $MenuPanel/VBoxContainer
@onready var menu_panel := $MenuPanel

var unit_ref: Unit = null

func show_items(unit: Unit, position: Vector2):
	unit_ref = unit
	
	# Hapus tombol lama
	for child in button_container.get_children():
		child.queue_free()

	# Tambahkan tombol baru untuk tiap item
	for item in unit.item_list:
		var button = item_button_scene.instantiate()
		var uses = unit.item_uses.get(item.item_name, 0)
		button.text = "%s (%d)" % [item.item_name, uses]
		button.pressed.connect(_on_item_button_pressed.bind(item))
		button_container.add_child(button)

	# Tampilkan panel
	menu_panel.global_position = position
	menu_panel.visible = true

func _on_item_button_pressed(item):
	"""
	Fungsi ini dieksekusi saat pemain mengklik tombol item.
	Ini adalah revisi dari kode Anda, sekarang dengan konteks yang lengkap.
	"""
	# Pastikan kita punya referensi unit yang valid
	if not unit_ref:
		return

	# --- LANGKAH 3: JALANKAN LOGIKA ANDA YANG SUDAH BENAR ---
	# 1. Gunakan item pada unit (panggil fungsi di unit.gd)
	#    Pastikan Anda memiliki fungsi 'use_item' di script Unit Anda.
	unit_ref.use_item(item)
	
	# 2. Pancarkan sinyal untuk memberitahu GameScene
	emit_signal("item_used", item)
	
	# 3. Sembunyikan menu
	menu_panel.visible = false
