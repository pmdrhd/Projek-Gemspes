extends Node3D

# Skrip ini akan mengontrol semua suara yang berhubungan dengan mobil.

# === REFERENSI KE SEMUA PEMUTAR AUDIO & TIMER ===
@onready var engine_sound: AudioStreamPlayer3D = $EngineSound
@onready var gear_shift_sfx: AudioStreamPlayer3D = $GearShiftSFX
@onready var shift_timer: Timer = $ShiftTimer

# === PENGATURAN GIGI / STAGE ===
var gears = [
	{"threshold": 20.0, "min_pitch": 0.8, "max_pitch": 1.8}, # Gigi 1
	{"threshold": 40.0, "min_pitch": 1.2, "max_pitch": 2.0}, # Gigi 2
	{"threshold": 80.0, "min_pitch": 1.5, "max_pitch": 2.1}, # Gigi 3
	{"threshold": 120.0,"min_pitch": 1.8, "max_pitch": 2.5}, # Gigi 4
	{"threshold": 150.0,"min_pitch": 2.2, "max_pitch": 2.9}  # Gigi 5
]
var current_gear_index: int = 0
var is_shifting: bool = false
@export var idle_pitch: float = 0.6


func _ready() -> void:
	shift_timer.timeout.connect(_on_shift_timer_timeout)


# =============================================================
# PERBAIKAN ADA DI BARIS INI
# =============================================================
# Fungsi publik ini sekarang menerima 4 argumen, termasuk is_game_over
func update_audio(current_speed: float, _input_x: float, delta: float, is_game_over: bool):
# =============================================================
	# Logika untuk kondisi game over
	if is_game_over:
		gear_shift_sfx.stop()
		engine_sound.pitch_scale = move_toward(engine_sound.pitch_scale, idle_pitch, 2.0 * delta)
		return # Hentikan eksekusi fungsi lebih lanjut

	# Jalankan logika audio normal jika game tidak berakhir
	_update_engine_pitch(current_speed, delta)
	# _update_tire_screech(_input_x, delta) # Aktifkan jika Anda menggunakan suara belok


func _update_engine_pitch(speed: float, delta: float):
	# Logika Pindah Gigi (Naik) dengan DELAY
	if current_gear_index < gears.size() - 1 and not is_shifting:
		if speed >= gears[current_gear_index].threshold:
			is_shifting = true
			gear_shift_sfx.stop()
			gear_shift_sfx.play()
			shift_timer.start()
	
	# Atur Volume & Pitch Mesin Berdasarkan Status Pindah Gigi
	if is_shifting:
		engine_sound.volume_db = move_toward(engine_sound.volume_db, -40, 80 * delta)
	else:
		engine_sound.volume_db = move_toward(engine_sound.volume_db, 0, 40 * delta)
		
		var gear_data = gears[current_gear_index]
		var start_speed = 0.0
		if current_gear_index > 0:
			start_speed = gears[current_gear_index - 1].threshold

		var new_pitch = remap(
			speed,
			start_speed,
			gear_data.threshold,
			gear_data.min_pitch,
			gear_data.max_pitch
		)
		engine_sound.pitch_scale = clamp(new_pitch, gear_data.min_pitch, gear_data.max_pitch)


func _on_shift_timer_timeout():
	if current_gear_index < gears.size() - 1:
		current_gear_index += 1
	
	is_shifting = false
