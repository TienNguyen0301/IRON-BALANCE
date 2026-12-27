extends SceneTree
## Toi uu: muc do hoa, linh dung vat khi can, gop hinh, cach nap anh. godot --headless --path . -s tests/test_toiuu.gd
var good := 0
var bad := 0


func ok(yes: bool, what: String) -> void:
	if yes:
		good += 1
	else:
		bad += 1
		print("HONG: ", what)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	root.get_node("Progress").keep = false
	gfx()
	await foe()
	batch()
	images()
	print("%d dat, %d hong" % [good, bad])
	quit(1 if bad else 0)


func gfx() -> void:
	var G: GDScript = load("res://game/flail/gfx.gd")
	var port := SubViewport.new()
	root.add_child(port)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	var last := 9.0
	for wide: int in [720, 1080, 1440]:
		port.size = Vector2i(wide, wide * 2)
		last = 9.0
		for i in G.LEVELS.size():
			G.level = i
			G._held = false
			G.apply(port, sun)
			var drawn := port.scaling_3d_scale * wide
			ok(drawn >= minf(wide, 1080.0) * 0.69, "muc %d man %d ve %d diem ngang: qua mo" % [i, wide, drawn])
			ok(port.scaling_3d_scale <= last, "xuong nac thi khong net hon")
			ok(port.texture_mipmap_bias <= 0.0 and port.texture_mipmap_bias >= -1.0, "bu net hinh vua phai")
			ok(sun.shadow_enabled == G.LEVELS[i][3], "bong nang dung muc")
			last = port.scaling_3d_scale
	G.level = 1
	G._held = false
	G._at = -G.REST
	var w: Node = G.Watch.new()
	w.sun = sun
	sun.add_child(w)
	ok(not G.lower() and G.level == 1, "dang co nguoi canh thi noi khac khong duoc ha chong len")
	w.judge(0.03, 0.6)
	ok(G.level == 2, "nguoi canh thi ha duoc")
	G._at = -G.REST
	w.judge(0.0299, 0.6)
	ok(G.level == 1 and G._held, "ha ma khong nhanh hon thi tra lai va thoi han")
	sun.free()
	G._at = -G.REST
	ok(not G.lower() and G.level == 1, "tran sau khong ha len ha xuong nua")
	G._held = false
	G.level = -1
	port.free()
	G.current()
	ok(root.canvas_item_default_texture_filter == Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "hinh 2D lay ban thu nho")


## Linh trong tran that: thanh mau va chu chi dung khi can, dam dong thi doi dang cach khung nhung khong ai dung im.
func foe() -> void:
	var F: GDScript = load("res://game/flail/flail.gd")
	F.current = 17
	F.mode = ""
	seed(4)
	change_scene_to_file("res://game/flail/flail.tscn")
	for i in 6:
		await process_frame
	var g := current_scene
	g.set_process(false)
	var list: Array = g.view._views.values()
	ok(list.size() > 20, "man 17 dong linh")
	ok(list.all(func(v: Node) -> bool: return v._has.is_empty() or v.data.hp < v.data.max_hp or v.data.boss), "linh con nguyen thi chua dung thanh mau")
	var v: Node = list.filter(func(x: Node) -> bool: return not x._beast and not x.data.boss)[0]
	v.data.hp = v.data.max_hp * 0.5
	v._after(Basis.IDENTITY, 0.016)
	ok(v._has.has("bar") and v._bar.visible and absf(v._bar_fill.scale.x - 0.5) < 0.01, "trung don thi hien nua thanh mau")
	v.data.hp = v.data.max_hp
	v._after(Basis.IDENTITY, 0.016)
	ok(not v._bar.visible, "day mau thi an thanh mau")
	v.say("THU", 1.0)
	v.animate(1.0, Basis.IDENTITY, true, 0.016)
	ok(v._say.visible and v._say.text == "THU", "noi duoc")
	var turned := {}
	for k in 4:
		for x: Node in list:
			if not x._beast:
				var was: Vector2 = x._step
				x.animate(1.0 + k * 0.7, Basis.IDENTITY, true, 0.016)
				turned[x] = turned.get(x, 0) + int(x._step != was)
		await process_frame
	ok(turned.values().all(func(n: int) -> bool: return n >= 1), "dam dong: ai cung buoc chan")
	ok(turned.values().any(func(n: int) -> bool: return n < 4), "dam dong: co nguoi nghi cach khung")
	g.free()


func batch() -> void:
	var B: GDScript = load("res://game/flail/batch.gd")
	var n := Node3D.new()
	root.add_child(n)
	var want := AABB()
	var tris := 0
	for i in 5:
		var m := MeshInstance3D.new()
		var c := BoxMesh.new()
		c.size = Vector3(1, 1 + i, 1)
		var ink := StandardMaterial3D.new()
		ink.albedo_color = Color(0.2 * i, 0.5, 0.3)
		c.material = ink
		m.mesh = c
		m.position = Vector3(i * 2, 0, 0)
		m.rotation.z = 0.3 * i
		n.add_child(m)
		want = want.merge(m.transform * m.get_aabb()) if i else m.transform * m.get_aabb()
		tris += c.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()
	B.fuse(n, "thu")
	ok(n.get_child_count() == 1, "nam khoi thanh mot luoi")
	var one: MeshInstance3D = n.get_child(0)
	ok(one.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() == tris, "du tam giac")
	var got := one.get_aabb()
	ok(got.position.distance_to(want.position) < 0.3 and got.end.distance_to(want.end) < 0.3, "dung cho dung co")
	var two := Node3D.new()
	root.add_child(two)
	ok(B.again(two, "thu") and (two.get_child(0) as MeshInstance3D).mesh == one.mesh, "mon giong nhau dung chung luoi")
	ok(not B.again(two, "chua co"), "chua gop thi bao chua co")
	var pile: RefCounted = B.new()
	for i in 6:
		pile.add("props/crate", Transform3D(Basis.IDENTITY, Vector3(i, 0, 0.5 + i * 0.1)))
	var many := Node3D.new()
	root.add_child(many)
	pile.flush(many)
	ok(many.get_child_count() == B.parts("props/crate").size(), "sau thung mot lan ve")
	ok((many.get_child(0) as MultiMeshInstance3D).multimesh.instance_count == 6, "du sau thung")
	for x: Node in [n, two, many]:
		x.free()


## Quen chay tools/tune_images.py sau khi them hinh thi bao ngay.
func images() -> void:
	for dir: String in ["res://assets/textures/vfx", "res://assets/ui/hero", "res://assets/ui/relic", "res://assets/ui/arena", "res://assets/ui/shop", "res://assets/ui/skill", "res://assets/ui/up"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".png.import"):
				ok("mipmaps/generate=true" in FileAccess.get_file_as_string(dir + "/" + f), "%s/%s chua co ban thu nho: chay python tools/tune_images.py" % [dir, f])
