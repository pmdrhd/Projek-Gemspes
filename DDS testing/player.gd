extends CharacterBody3D

const SPEED = 5.0
var score: int = 0
var last_x: float = 0.0   # posisi X sebelumnya untuk cek perpindahan
var using_debug_camera: bool = false   # flag untuk tahu kamera mana yang aktif

@onready var score_label: Label = get_node("/root/World/CanvasLayer/ScoreLabel")
@onready var normal_camera: Camera3D = get_node("/root/World/Player/Camera3D")
@onready var debug_camera: Camera3D = get_node("/root/World/Player/CameraDebug")

func _ready() -> void:
	# simpan posisi awal supaya ada pembanding
	last_x = global_position.x
	# tampilkan skor awal di UI
	score_label.text = "Score: %d" % score
	
	# pastikan kamera normal aktif dulu
	normal_camera.current = true
	debug_camera.current = false

func _physics_process(_delta: float) -> void:
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
		velocity.x = direction.x * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()
	
	var collision = get_last_slide_collision()
	if collision:
		print("Collided with: ", collision.get_collider())

		# Instead of quitting, trigger game over via TerrainController
		var terrain = get_node_or_null("/root/World/TerrainController")
		if terrain:
			terrain._trigger_game_over()

	# sistem skor dicek jika ada perubahan gerakan pada mobil
	if abs(global_position.x - last_x) >= 1.0:
		add_score(1)
		last_x = global_position.x

	# cek input toggle kamera
	if Input.is_action_just_pressed("ui_up"):
		toggle_camera()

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
