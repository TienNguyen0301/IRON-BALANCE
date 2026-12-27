extends SceneTree
## Chup 6 bay thanh hinh the mua: godot --path . --resolution 512x512 -s tools/make_trap_icons.gd
const TRAPS := {"ballista": 150.0, "hammer": 35.0, "spikes": 30.0, "stone": 215.0, "bridge": 205.0, "cage": 30.0}
const FILES := {"ballista": "ballista", "hammer": "counterweight_hammer", "spikes": "spike_trap", "stone": "stone_launcher", "bridge": "drawbridge", "cage": "holding_cage"}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(512, 512)
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	v.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.light_energy = 1.9
	v.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(cam)
	for id: String in TRAPS:
		var n: Node3D = (load("res://assets/models/traps/%s.glb" % FILES[id]) as PackedScene).instantiate()
		n.rotation_degrees.y = TRAPS[id]
		v.add_child(n)
		cam.size = 3.9
		cam.look_at_from_position(Vector3(0, 1.35, 0) + Vector3(0, 4.0, 8.0), Vector3(0, 1.35, 0))
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := v.get_texture().get_image()
		var box := img.get_used_rect()
		var side := maxi(box.size.x, box.size.y) + 12
		var out := Image.create_empty(side, side, false, img.get_format())
		out.blit_rect(img, box, (Vector2i(side, side) - box.size) / 2)
		out.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		out.save_png("res://assets/ui/siege/trap_%s.png" % id)
		n.free()
	quit()
