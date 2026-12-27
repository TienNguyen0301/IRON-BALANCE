extends SceneTree
## Chup chan dung cac nhan vat va bo do rieng: godot --path . --resolution 512x512 -s tools/make_hero_icons.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var Crew: Script = load("res://game/flail/crew.gd")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/ui/hero"))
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
	var list := {}
	for id: String in Crew.HEROES:
		list[id] = Crew.HEROES[id].model
	for id: String in Crew.OUTFITS:
		if Crew.OUTFITS[id].size() > 6:
			list[id] = Crew.OUTFITS[id][6].model
	var worn := {}                       # ten hinh -> [nguoi, mau ao]
	for who: String in Crew.HEROES:
		for id: String in Crew.OUTFITS:
			if id != "" and Crew.OUTFITS[id].size() <= 6 and Crew.fits(who, id):
				list["%s_%s" % [who, id]] = Crew.HEROES[who].model
				worn["%s_%s" % [who, id]] = [who, id]
	for id: String in list:
		var n: Node3D = (load("res://assets/models/%s.glb" % list[id]) as PackedScene).instantiate()
		v.add_child(n)
		if worn.has(id):
			Crew.dress(n, worn[id][0], worn[id][1])
		n.rotation.y = 0.35
		var sk := n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var head := (sk.global_transform * sk.get_bone_global_rest(sk.find_bone("Head"))).origin
		cam.look_at_from_position(head + Vector3(0, 0.22, 2.75), head + Vector3(0, 0.12, 0))
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := v.get_texture().get_image()
		img.resize(320, 320, Image.INTERPOLATE_LANCZOS)
		img.save_png("res://assets/ui/hero/%s.png" % id)
		n.queue_free()
	quit()
