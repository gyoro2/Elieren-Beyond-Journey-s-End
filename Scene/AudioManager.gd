# File: AudioManager.gd

extends Node

@onready var music_player = $MusicPlayer
@onready var sfx_player = $SFXPlayer # <-- Tambahkan ini

# Jalur musik yang sedang diputar untuk menghindari restart
var current_music_path: String = ""

# FUNGSI MUSIK (sudah diperbaiki)
func play_music(path: String, volume_db: float = -10.0, force_restart: bool = false):
	# Cek jika musik yang sama sudah diputar dan tidak ada perintah restart
	if current_music_path == path and music_player.playing and not force_restart:
		return

	var new_music = load(path)
	if new_music:
		music_player.stream = new_music
		music_player.volume_db = volume_db
		music_player.play()
		current_music_path = path

func stop_music():
	music_player.stop()
	current_music_path = ""

func pause_music():
	music_player.set_paused(true)

func resume_music():
	music_player.set_paused(false)

# --- FUNGSI BARU UNTUK MEMUTAR EFEK SUARA ---
func play_sfx(path: String, volume_db: float = 0.0):
	# Muat file suara
	var new_sfx = load(path)
	if new_sfx:
		sfx_player.stream = new_sfx
		sfx_player.volume_db = volume_db
		sfx_player.play()
