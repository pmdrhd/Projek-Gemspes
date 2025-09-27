extends Node3D
class_name TerrainController

## Holds the catalog of loaded terrain block scenes
var TerrainBlocks: Array = []
var TerrainObjects: Array = []

## The set of terrain blocks currently in the viewport
var terrain_belt: Array[MeshInstance3D] = []

var active_obstacles: Array[Node3D] = []
var game_over: bool = false

@export var terrain_velocity: float = 70.0
@export var object_spawn_chance: float = 0.2
@export var num_terrain_blocks = 10

## Path to directory holding the terrain block scenes
@export_dir var terrain_blocks_path = "res://terrain_roads"
@export_dir var terrain_objects_path = "res://terrain_objects"


func _ready() -> void:
	_load_terrain_scenes(terrain_blocks_path, TerrainBlocks)
	_load_terrain_scenes(terrain_objects_path, TerrainObjects)
	_init_blocks(num_terrain_blocks)


func _physics_process(delta: float) -> void:
	if game_over:
		return

	_progress_terrain(delta)
	_progress_obstacles(delta)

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


func _trigger_game_over() -> void:
	print("GAME OVER")
	game_over = true
	terrain_velocity = 0.0

	# Stop all obstacles too
	for obstacle in active_obstacles:
		if is_instance_valid(obstacle):
			# disable their movement by removing from list
			obstacle.set_process(false)

	# Optionally, also freeze the player controls
	var player = get_node_or_null("/root/World/Player")
	if player:
		player.set_process(false)


## Pick a terrain block
func _pick_random_block() -> PackedScene:
	return TerrainBlocks.pick_random()


## Pick an object, taking into account its spawn_chance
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

		# chance to spawn object on each block
		if randf() < object_spawn_chance:
			_spawn_object_on_block(block)


func _progress_terrain(delta: float) -> void:
	for block in terrain_belt:
		block.position.z += terrain_velocity * delta

	if terrain_belt[0].position.z >= get_block_length(terrain_belt[0]):
		var last_terrain = terrain_belt[-1]
		var first_terrain = terrain_belt.pop_front()

		var block = _pick_random_block().instantiate()
		_append_to_far_edge(last_terrain, block)
		add_child(block)
		terrain_belt.append(block)
		first_terrain.queue_free()

		# chance to spawn object on new block
		if randf() < object_spawn_chance:
			_spawn_object_on_block(block)


func get_block_length(block: MeshInstance3D) -> float:
	var aabb = block.get_mesh().get_aabb()
	return aabb.size.z * block.scale.z


func _append_to_far_edge(target_block: MeshInstance3D, appending_block: MeshInstance3D) -> void:
	var target_len = get_block_length(target_block)
	appending_block.position.z = target_block.position.z - target_len

func get_shape_bounds(col: CollisionShape3D, scale: Vector3) -> Dictionary:
	var shape = col.shape
	var result = {
		"size": Vector3.ZERO,
		"bottom": 0.0,
		"height": 0.0
	}

	match shape:
		BoxShape3D:
			var box: BoxShape3D = shape
			var size: Vector3 = box.size * scale
			result.size = size
			result.height = size.y
			result.bottom = col.position.y - (size.y / 2.0)

		CapsuleShape3D:
			var cap: CapsuleShape3D = shape
			var height = (cap.height + cap.radius * 2.0) * scale.y
			result.size = Vector3(cap.radius * 2.0 * scale.x, height, cap.radius * 2.0 * scale.z)
			result.height = height
			result.bottom = col.position.y - (height / 2.0)

		CylinderShape3D:
			var cyl: CylinderShape3D = shape
			var height = cyl.height * scale.y
			result.size = Vector3(cyl.radius * 2.0 * scale.x, height, cyl.radius * 2.0 * scale.z)
			result.height = height
			result.bottom = col.position.y - (height / 2.0)

		SphereShape3D:
			var sph: SphereShape3D = shape
			var size = Vector3(sph.radius * 2.0, sph.radius * 2.0, sph.radius * 2.0) * scale
			result.size = size
			result.height = size.y
			result.bottom = col.position.y - (size.y / 2.0)

		_:
			push_warning("Shape type not supported: %s" % [shape])
	
	return result

func _spawn_object_on_block(block: MeshInstance3D) -> void:
	var obj_scene = _pick_random_object()
	if obj_scene == null:
		return
	var obj = obj_scene.instantiate()

	# bounds jalan
	var aabb_block = block.get_mesh().get_aabb()
	var width = aabb_block.size.x * block.scale.x
	var length = aabb_block.size.z * block.scale.z
	var block_bottom: float = block.position.y  # road.tscn rata di Y=0

	# ✅ pakai fungsi general untuk collider
	var col: CollisionShape3D = obj.get_node("StaticBody3D/CollisionShape3D")
	var bounds = get_shape_bounds(col, obj.scale)
	var obj_height: float = bounds.height
	var obj_bottom: float = bounds.bottom

	# spawn range
	var spawn_x_range: Vector2 = obj.spawn_x_range
	var half_width = width / 2.0
	var min_x = lerp(-half_width, half_width, (spawn_x_range.x + 1.0) / 2.0)
	var max_x = lerp(-half_width, half_width, (spawn_x_range.y + 1.0) / 2.0)

	# posisi obstacle
	obj.position = block.position
	obj.position.x = block.position.x + randf_range(min_x, max_x)
	obj.position.z = block.position.z - length / 2.0

	# ✅ pasin dasar collider ke dasar jalan
	obj.position.y = block_bottom - obj_bottom

	print("Collider bounds:", bounds)

	add_child(obj)
	active_obstacles.append(obj)


func _load_terrain_scenes(target_path: String, target_array: Array) -> void:
	var dir = DirAccess.open(target_path)
	if dir == null:
		push_error("Could not open directory: " + target_path)
		return

	for scene_path in dir.get_files():
		if scene_path.ends_with(".tscn"):  # only load scene files
			print("Loading scene: " + target_path + "/" + scene_path)
			target_array.append(load(target_path + "/" + scene_path))
