# =========================================================================
# Player.gd (HASIL PENGGABUNGAN)
# Script ini menggabungkan semua fitur dari kedua versi yang diberikan,
# termasuk gerakan dasar, sistem skor, audio, kamera ganda, efek mabuk,
# dan logika UI game over/restart.
# =========================================================================
extends CharacterBody3D

# =============================================================
# KONSTANTA DAN VARIABEL UMUM
# =============================================================
const SPEED = 5.0
var score: int = 0
var game_is_over: bool = false
var high_score: int = 0 # Skor tertinggi hanya berlaku untuk sesi permainan saat ini

# EFEK MABUK (Diatur untuk kehalusan dan aktif dari awal)
var is_drunk: bool = true
var drunk_intensity: float = 0.8
var drunk_speed: float = 2.5
var drunk_time: float = 0.0

# =============================================================
# REFERENSI NODE
# =============================================================
@export var terrain_controller: Node3D
@onready var engine_audio = $Audio

# Variabel untuk kamera
var using_debug_camera: bool = false
@onready var normal_camera: Camera3D = $Camera3D
@onready var debug_camera: Camera3D = $CameraDebug

# PASTIKAN PATH UI INI SESUAI DENGAN STRUKTUR SCENE ANDA:
@onready var score_label: Label = get_node("/root/World/CanvasLayer/ScoreLabel")
@onready var game_over_ui: Control = get_node("/root/World/GameOverUI/ColorRect")
@onready var final_score_label: Label = get_node("/root/World/GameOverUI/ColorRect/VBoxContainer/FinalScoreLabel")
@onready var high_score_label: Label = get_node("/root/World/GameOverUI/ColorRect/VBoxContainer/HighScoreLabel")

# =============================================================
# FUNGSI BAWAAN GODOT
# =============================================================

func _ready() -> void:
	# Inisialisasi awal
	score_label.text = "Score: %d" % score
	score_label.visible = true
	
	if is_instance_valid(game_over_ui):
		game_over_ui.visible = false
	
	# Atur kamera utama
	normal_camera.current = true
	debug_camera.current = false
	
	# Hubungkan sinyal tombol Restart dari UI


# MENANGANI INPUT TOMBOL 'Z' (atau 'R') SAAT GAME OVER
func _input(event: InputEvent) -> void:
	# Hanya proses input jika game sudah over dan ter-pause
	if game_is_over:
		if event is InputEventKey:
			# Pengecekan tombol 'Z' di keyboard (seperti di kode asli)
			if event.keycode == KEY_Z and event.is_pressed():
				_on_restart_game() # Panggil fungsi restart

func _physics_process(delta: float) -> void:
	# Hentikan semua proses fisika jika game sudah berakhir
	if game_is_over:
		return
		
	# Ambil input gerakan dari pemain
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var horizontal_movement = input_dir.x
	
	# LOGIKA EFEK MABUK
	if is_drunk:
		drunk_time += delta
		# Gunakan sinus untuk menciptakan gerakan goyang yang halus
		var drunk_force = sin(drunk_time * drunk_speed) * drunk_intensity
		horizontal_movement += drunk_force
		# Batasi agar tidak terlalu liar
		horizontal_movement = clamp(horizontal_movement, -1.2, 1.2)
	
	# Hitung arah gerakan final
	var direction := (transform.basis * Vector3(horizontal_movement, 0, input_dir.y)).normalized()
	
	# Terapkan kecepatan ke velocity
	if direction:
		velocity.x = direction.x * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()
	
	# Pengecekan Tabrakan (Pemicu Game Over)
	var collision = get_last_slide_collision()
	if collision:
		if terrain_controller:
			terrain_controller._trigger_game_over()
			show_game_over_ui()

	# Sistem Skor Berbasis Jarak Tempuh Terrain (lebih dinamis)
	if terrain_controller:
		var distance_traveled = terrain_controller.terrain_velocity * delta
		var score_increment = int(distance_traveled * 5.0) # Pengali agar skor lebih terasa
		
		if score_increment > 0:
			add_score(score_increment)
	
	# Cek input untuk mengganti kamera
	if Input.is_action_just_pressed("toggle_camera"):
		toggle_camera()
		
	# Jembatan ke sistem audio
	if terrain_controller:
		var current_speed = terrain_controller.terrain_velocity
		var is_terrain_over = terrain_controller.game_over
		var input_x = input_dir.x
		
		engine_audio.update_audio(current_speed, input_x, delta, is_terrain_over)

# =============================================================
# FUNGSI UTILITY & LOGIKA GAME
# =============================================================

func add_score(points: int) -> void:
	score += points
	score_label.text = "Score: %d" % score

func toggle_camera() -> void:
	using_debug_camera = !using_debug_camera
	if using_debug_camera:
		debug_camera.current = true
		normal_camera.current = false
		print("Switched to Debug Camera")
	else:
		normal_camera.current = true
		debug_camera.current = false
		print("Switched to Normal Camera")

func set_drunk_effect(active: bool) -> void:
	is_drunk = active

func show_game_over_ui() -> void:
	# Pastikan fungsi ini hanya berjalan sekali
	if game_is_over:
		return
	
	game_is_over = true
	
	# Update Skor Tertinggi untuk sesi ini
	if score > high_score:
		high_score = score
	
	# Matikan efek saat game over
	set_drunk_effect(false)
	
	# Tampilkan UI Game Over
	if is_instance_valid(game_over_ui):
		game_over_ui.visible = true
	
	# Tampilkan skor terakhir dan skor tertinggi
	if is_instance_valid(final_score_label):
		final_score_label.text = "Skor Akhir: %d" % score
	if is_instance_valid(high_score_label):
		high_score_label.text = "Skor Tertinggi: %d" % high_score
	
	# Sembunyikan label skor utama dan pause game
	score_label.visible = false
	get_tree().paused = true # Pause game agar input 'Z' bisa bekerja dengan efektif

# =============================================================
# FUNGSI RESTART GAME
# =============================================================

# Fungsi utama untuk mengurus restart (Dipanggil oleh Tombol UI dan Tombol Keyboard)
func _on_restart_game() -> void:
	# 1. Pastikan game tidak lagi di-pause agar proses ganti scene berjalan lancar
	get_tree().paused = false
	
	# 2. Muat ulang scene "world.tscn". Pastikan path ini benar.
	get_tree().change_scene_to_file("res://world.tscn")
	
# Fungsi untuk sinyal dari tombol UI: Cukup panggil fungsi restart utama
func _on_restart_button_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
# KALAU NABRAK PEMBATAS JALAN GABISA RESTART MOHON DIBETULKAN ADMIN
