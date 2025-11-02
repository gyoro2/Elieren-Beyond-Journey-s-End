extends Control

# Sinyal untuk tombol menu utama
signal end_turn_pressed
signal back_to_menu_pressed
signal cancel

# Sinyal baru yang spesifik untuk memberitahu GameScene
# algoritma AI mana yang dipilih oleh pemain.
signal algorithm_selected(algo_name: String)

# Ambil referensi ke semua node UI yang penting
@onready var btn_end_turn = $VBoxContainer/EndTurnButton
@onready var btn_main_menu = $VBoxContainer/BackToMenuButton
@onready var btn_cancel = $VBoxContainer/CancelButton
@onready var btn_minimax = $VBoxContainer/BtnMinimax
@onready var btn_minimax_approx = $VBoxContainer/BtnMinimaxApprox
# Tambahkan referensi ke tombol Alpha-Beta Pruning
@onready var btn_alphabetapruning = $VBoxContainer/BtnAlphaBetaPruning
@onready var label_status = $VBoxContainer/StatusLabel

func _ready():
	# Hubungkan sinyal 'pressed' dari setiap tombol ke fungsi yang sesuai
	btn_end_turn.pressed.connect(_on_end_turn_pressed)
	btn_main_menu.pressed.connect(_on_back_to_menu_pressed)
	btn_cancel.pressed.connect(_on_cancel_pressed)
	
	# Hubungkan semua tombol algoritma ke satu fungsi penangan yang sama,
	# tetapi dengan parameter yang berbeda.
	btn_minimax.pressed.connect(func(): _on_algo_button_pressed("Minimax"))
	btn_minimax_approx.pressed.connect(func(): _on_algo_button_pressed("Minimax Approximation"))
	# Tambahkan baris ini untuk Alpha-Beta Pruning
	btn_alphabetapruning.pressed.connect(func(): _on_algo_button_pressed("Alpha-Beta Pruning"))
	
	# Sembunyikan panel saat game dimulai
	hide()

# --- FUNGSI PENANGANAN SINYAL TOMBOL ---

func _on_end_turn_pressed():
	var button_click_sfx = "res://Source/Sound/Pilih.mp3" 
	AudioManager.play_sfx(button_click_sfx)
	"""Dipanggil saat tombol 'End Turn' ditekan."""
	emit_signal("end_turn_pressed")
	hide()

func _on_back_to_menu_pressed():
	var button_click_sfx = "res://Source/Sound/Pilih.mp3" 
	AudioManager.play_sfx(button_click_sfx)
	"""Dipanggil saat tombol 'Back To Menu' ditekan."""
	emit_signal("back_to_menu_pressed")
	hide()

func _on_cancel_pressed():
	var button_click_sfx = "res://Source/Sound/Pilih.mp3" 
	AudioManager.play_sfx(button_click_sfx)
	"""Dipanggil saat tombol 'Cancel' ditekan."""
	emit_signal("cancel")
	hide()

func _on_algo_button_pressed(algo_name: String):
	var button_click_sfx = "res://Source/Sound/Pilih.mp3" 
	AudioManager.play_sfx(button_click_sfx)
	"""
	Dipanggil saat tombol 'Minimax' atau 'Minimax Approximation' ditekan.
	Memancarkan sinyal dengan nama algoritma yang dipilih.
	"""
	emit_signal("algorithm_selected", algo_name)
	# Perbarui label untuk memberikan feedback visual kepada pemain
	update_status_label("AI Algorithm: " + algo_name)

# --- FUNGSI PEMBANTU ---

func update_status_label(text: String):
	"""Memperbarui teks pada label status."""
	if label_status:
		label_status.text = text

func show_panel(current_algo: String):
	"""Fungsi untuk menampilkan panel dari GameScene."""
	update_status_label("AI Algorithm: " + current_algo)
	show()
