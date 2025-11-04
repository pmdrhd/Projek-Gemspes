extends Node3D
class_name TerrainController
 
## Holds the catalog of loaded terrain block and object scenes
@export var TerrainBlocks: Array[PackedScene] = []
@export var TerrainObjects: Array[PackedScene] = []

## The set of terrain blocks and active obstacles in the viewport
var terrain_belt: Array[Node3D] = []
var active_obstacles: Array[Node3D] = []
 
## Flag to check if the game has ended
var game_over: bool = false
 
# =============================================================
# FITUR AKSELERASI DARI SKRIP PERTAMA
# =============================================================
@export var initial_velocity: float = 30.0
@export var max_velocity: float = 40.0
@export var acceleration: float = 0.75
var terrain_velocity: float = 0.0
static var is_restarting: bool = false
# =============================================================
 
# === PENGATURAN DARI SKRIP KEDUA ===
@export var object_spawn_chance: float = 0.25
@export var num_terrain_blocks = 10
@onready var controls_ui = get_node("/root/World/CanvasLayer/ControlsUI")
@onready var start_timer = $StartTimer
@onready var game_over_ui = get_node("/root/World/GameOverUI/ColorRect")
@onready var final_score_label = get_node("/root/World/GameOverUI/ColorRect/VBoxContainer/FinalScoreLabel")
func _on_start_timer_timeout():
	# 1. Kembalikan waktu seperti semula (Unpause)
	get_tree().paused = false
	# 2. Sembunyikan UI Kontrol
	controls_ui.visible = false
	
func _ready() -> void:
	# Atur kecepatan awal dari logika akselerasi
	terrain_velocity = initial_velocity
	_init_blocks(num_terrain_blocks)
	if is_restarting:
		# JIKA INI ADALAH RESTART:
		# 1. Pastikan game tidak di-pause
		get_tree().paused = false
		# 2. Sembunyikan UI Kontrol
		controls_ui.visible = false
		# 3. Turunkan "bendera"
		is_restarting = false
	else:
		# JIKA INI BUKAN RESTART (pertama kali main dari main menu):
		# Jalankan logika transisi 5 detik seperti biasa
		get_tree().paused = true
		controls_ui.visible = true
		start_timer.timeout.connect(_on_start_timer_timeout)
		start_timer.start()
 
func _physics_process(delta: float) -> void:
	# Hentikan semua pergerakan jika game sudah berakhir
	if game_over:
		return
 
	# LOGIKA AKSELERASI: Tambahkan kecepatan setiap frame jika belum maksimal
	if terrain_velocity < max_velocity:
		terrain_velocity += acceleration * delta
	terrain_velocity = clamp(terrain_velocity, 0, max_velocity)
 
	# Lanjutkan pergerakan terrain dan obstacles
	_progress_terrain(delta)
	_progress_obstacles(delta)
 
 
func _trigger_game_over() -> void:
	if game_over:
		return
		
	print("GAME OVER")
	game_over = true
	terrain_velocity = 0.0
	# 1. Ambil skor dari player
	var player = get_node_or_null("/root/World/Player")
	var final_score = 0
	if player:
		# Pastikan nama variabel di player.gd adalah 'score'
		final_score = player.score 
	
	# 2. Update label skor akhir
	final_score_label.text = "Final Score: %d" % final_score
	
	# 3. Tampilkan layar game over
	game_over_ui.visible = true
	# =============================================================
 
 
# ======================================================================
# SEMUA FUNGSI LAINNYA DI AMBIL DARI SKRIP KEDUA ANDA (SUDAH BAGUS)
# TIDAK ADA PERUBAHAN DI BAWAH INI
# ======================================================================
 
func _progress_obstacles(delta: float) -> void:
	for obstacle in active_obstacles:
		if not is_instance_valid(obstacle):
			continue
		obstacle.position.z += terrain_velocity * delta
 
		var player = get_node_or_null("/root/World/Player")
		if player:
			var hitbox = obstacle.get_node_or_null("Area3D")
			if hitbox and hitbox.get_overlapping_bodies().has(player):
				_trigger_game_over()
 
func _pick_random_block() -> PackedScene:
	return TerrainBlocks.pick_random()
 
func _pick_random_object() -> PackedScene:
	var candidates: Array = []
	for obj_scene in TerrainObjects:
		var obj = obj_scene.instantiate()
		if randf() < obj.spawn_chance:
			candidates.append(obj_scene)
		obj.queue_free()
	if candidates.is_empty():
		return null
	return candidates.pick_random()
 
func _init_blocks(number_of_blocks: int) -> void:
	for block_index in range(number_of_blocks):
		var block = _pick_random_block().instantiate()
		if block_index == 0:
			block.position.z = 0
		else:
			_append_to_far_edge(terrain_belt[block_index - 1], block)
		add_child(block)
		terrain_belt.append(block)
		if randf() < object_spawn_chance:
			_spawn_object_on_block(block)
 
func _progress_terrain(delta: float) -> void:
	for block in terrain_belt:
		block.position.z += terrain_velocity * delta
 
	if terrain_belt.is_empty(): return
 
	if terrain_belt[0].position.z >= get_block_length(terrain_belt[0]):
		var last_terrain = terrain_belt[-1]
		var first_terrain = terrain_belt.pop_front()
 
		var block = _pick_random_block().instantiate()
		_append_to_far_edge(last_terrain, block)
		add_child(block)
		terrain_belt.append(block)
		first_terrain.queue_free()
		if randf() < object_spawn_chance:
			_spawn_object_on_block(block)
 
func get_block_length(block: Node3D) -> float:
	# Try to find a MeshInstance3D inside the block, no matter what it’s named
	var mesh_instance := block.get_node_or_null("MeshInstance3D")
	if mesh_instance == null:
		# fallback: find the first MeshInstance3D anywhere in the children
		mesh_instance = block.find_child("", true, false) as MeshInstance3D
		if mesh_instance == null:
			push_error("No MeshInstance3D found in block: " + str(block.name))
			return 0.0
 
	var aabb = mesh_instance.mesh.get_aabb()
	return aabb.size.z * mesh_instance.scale.z
 
 
func _append_to_far_edge(target_block: Node3D, appending_block: Node3D) -> void:
	var target_len = get_block_length(target_block)
	appending_block.position.z = target_block.position.z - target_len
 
func _spawn_object_on_block(block: Node3D) -> void:
	var obj_scene = _pick_random_object()
	if obj_scene == null: 
		return
 
	var obj = obj_scene.instantiate()
 
	# Find the MeshInstance3D inside the terrain block
	var mesh_instance: MeshInstance3D = block.get_node_or_null("MeshInstance3D")
	if mesh_instance == null:
		mesh_instance = block.find_child("", true, false) as MeshInstance3D
		if mesh_instance == null:
			push_error("No MeshInstance3D found in block: " + str(block.name))
			return
 
	var aabb_block = mesh_instance.mesh.get_aabb()
	var width = aabb_block.size.x * mesh_instance.scale.x
	var length = aabb_block.size.z * mesh_instance.scale.z
 
	# Get spawn range info from object scene
	var spawn_x_range: Vector2 = obj.spawn_x_range
	var half_width = width / 2.0
	var min_x = lerp(-half_width, half_width, (spawn_x_range.x + 1.0) / 2.0)
	var max_x = lerp(-half_width, half_width, (spawn_x_range.y + 1.0) / 2.0)
 
	# Align object position with block
	obj.position = block.position
	obj.position.x += randf_range(min_x, max_x)
	obj.position.z -= length / 2.0
 
	add_child(obj)
	active_obstacles.append(obj)
 
 
func _load_terrain_scenes(target_path: String, target_array: Array) -> void:
	var dir = DirAccess.open(target_path)
	if dir == null:
		push_error("Could not open directory: " + target_path)
		return
	for scene_path in dir.get_files():
		if scene_path.ends_with(".tscn"):
			target_array.append(load(target_path + "/" + scene_path))


func _on_restart_button_pressed() -> void:
	is_restarting = true
	get_tree().reload_current_scene()


func _on_menu_button_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://main_menu.tscn")
