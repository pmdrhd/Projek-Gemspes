extends Control

func _ready() -> void:
	# Hubungkan sinyal button
	$PlayButton.pressed.connect(_on_play_pressed)
	$ExitButton.pressed.connect(_on_exit_pressed)


# Kalau tombol Play ditekan
func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://world.tscn")


# Kalau tombol Exit ditekan
func _on_exit_pressed() -> void:
	get_tree().quit()
