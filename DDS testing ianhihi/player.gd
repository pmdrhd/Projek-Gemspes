extends CharacterBody3D

# =============================================================
# REFERENSI DITAMBAHKAN KEMBALI UNTUK AUDIO
# =============================================================
@export var terrain_controller: Node3D
@onready var engine_audio = $Audio
# =============================================================

const SPEED = 5.0
var score: int = 0
var last_x: float = 0.0
var using_debug_camera: bool = false

@onready var score_label: Label = get_node("/root/World/CanvasLayer/ScoreLabel")
@onready var normal_camera: Camera3D = $Camera3D # Path lebih singkat jika kamera adalah anak dari Player
@onready var debug_camera: Camera3D = $CameraDebug # Path lebih singkat

func _ready() -> void:
	last_x = global_position.x
	score_label.text = "Score: %d" % score
	normal_camera.current = true
	debug_camera.current = false

func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
		velocity.x = direction.x * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()
	
	# Pengecekan tabrakan sudah benar
	var collision = get_last_slide_collision()
	if collision:
		if terrain_controller:
			terrain_controller._trigger_game_over()

	# Sistem skor sudah benar
	if abs(global_position.x - last_x) >= 1.0:
		add_score(1)
		last_x = global_position.x

	# Cek input toggle kamera (disarankan pakai action baru)
	if Input.is_action_just_pressed("toggle_camera"): # Disarankan pakai "toggle_camera"
		toggle_camera()
		
	# =============================================================
	# JEMBATAN KE SISTEM AUDIO DITAMBAHKAN KEMBALI
	# =============================================================
	if terrain_controller:
		# Ambil semua data yang dibutuhkan dari TerrainController
		var current_speed = terrain_controller.terrain_velocity
		var is_game_over = terrain_controller.game_over
		var input_x = input_dir.x
		
		# Panggil fungsi di EngineAudio dan kirim semua datanya
		engine_audio.update_audio(current_speed, input_x, delta, is_game_over)
	# =============================================================

func add_score(points: int) -> void:
	score += points
	score_label.text = "Score: %d" % score
	print("Score:", score)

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
