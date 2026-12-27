extends SceneTree
## Chup bon loai dau bua cua Bua Xich thanh hinh trong xuong: godot --path . --resolution 512x512 -s tools/make_arm_icons.gd
const ARMS := {"hammer": ["traps/counterweight_hammer", "Hammer", 35.0], "mace": ["props/captain_mace", "Body", 20.0], "gear": ["props/big_gear", "Gear", 25.0], "furnace": ["props/furnace", "Body", 25.0],
	"dragon": ["weapons/dragon_head", "Head", 35.0], "drum": ["weapons/bronze_drum", "Head", 15.0], "star": ["weapons/star_mace", "Head", 20.0], "anchor": ["weapons/storm_anchor", "Head", 25.0]}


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
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.light_energy = 1.9
	v.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(cam)
	for id: String in ARMS:
		var src: Node3D = (load("res://assets/models/%s.glb" % ARMS[id][0]) as PackedScene).instantiate()
		var n: Node3D = src.find_child(ARMS[id][1], true, false)
		n.owner = null
		n.get_parent().remove_child(n)
		src.free()
		v.add_child(n)
		n.position = Vector3.ZERO
		n.rotation_degrees = Vector3(0, ARMS[id][2], 0)
		var box := AABB()
		for m: MeshInstance3D in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
			var b := m.global_transform * m.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		var mid := box.get_center()
		cam.size = box.size.length() * 1.05
		cam.look_at_from_position(mid + Vector3(0, 3.0, 8.0), mid)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := v.get_texture().get_image()
		var used := img.get_used_rect()
		var side := maxi(used.size.x, used.size.y) + 12
		var out := Image.create_empty(side, side, false, img.get_format())
		out.blit_rect(img, used, (Vector2i(side, side) - used.size) / 2)
		out.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		out.save_png("res://assets/ui/kit/arm_%s.png" % id)
		n.free()
	quit()
