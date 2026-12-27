extends SceneTree
## Chup mat gach stone_lane tu tren xuong thanh anh lat san cho ban do dai.
## bash tools/godot.sh --path . --resolution 1024x1024 -s tools/bake_floor.gd

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.8
	cam.position = Vector3(0, 6, 0)
	cam.rotation_degrees.x = -90
	root.add_child(cam)
	cam.make_current()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.19, 0.2)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.9
	cam.environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 30, 0)
	sun.light_energy = 0.55
	root.add_child(sun)
	for x: float in [-1.2, 1.2]:
		for z: float in [-3.67, 0.0, 3.67]:
			var n: Node3D = (load("res://assets/models/environment/stone_lane.glb") as PackedScene).instantiate()
			n.position = Vector3(x, 0, z + 0.9)
			root.add_child(n)
	for i in 6:
		await process_frame
	var img := root.get_texture().get_image()
	img.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
	img.save_jpg("res://assets/textures/land/floor_stone.jpg", 0.9)
	quit()
