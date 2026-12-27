extends SceneTree
## Chup chan dung linh khong co tranh rieng (nem da, huc): godot --path . --resolution 512x512 -s tools/make_foe_icons.gd
const WHO := {"slinger": ["enemies/foot_soldier", "props/rock_spire", 0.42, Vector3(-0.62, 0.02, 0.25), Vector3(0, 0, 0.5)], "lancer": ["enemies/armored_guard", "props/captain_mace", 0.85, Vector3(-0.72, -0.55, 0.35), Vector3(0.2, 0, 0.35)]}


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
	env.ambient_light_energy = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	v.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_energy = 1.5
	v.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 18.0
	v.add_child(cam)
	for id: String in WHO:
		var o: Array = WHO[id]
		var n: Node3D = (load("res://assets/models/%s.glb" % o[0]) as PackedScene).instantiate()
		v.add_child(n)
		n.rotation.y = 0.35
		var sk := n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var head := (sk.global_transform * sk.get_bone_global_rest(sk.find_bone("Head"))).origin
		var held: Node3D = (load("res://assets/models/%s.glb" % o[1]) as PackedScene).instantiate()
		v.add_child(held)
		held.scale = Vector3.ONE * float(o[2])
		held.position = head + o[3]
		held.rotation = o[4]
		cam.look_at_from_position(head + Vector3(-0.1, 0.35, 4.6), head + Vector3(-0.1, 0.05, 0))
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := v.get_texture().get_image()
		img.resize(190, 190, Image.INTERPOLATE_LANCZOS)
		img.save_png("res://assets/ui/kit/foe_%s.png" % id)
		n.queue_free()
		held.queue_free()
	quit()
