extends SceneTree
## Kiem hieu ung, canh cong va am thanh (chay khong man hinh):
## godot --headless --path . -s tests/test_kyxao.gd

const SOUNDS := ["gate_shut", "gate_open", "ko", "reward", "rankup", "rise"]
var good := 0
var bad := 0


func _initialize() -> void:
	run.call_deferred()


func ok(what: String, fine: bool) -> void:
	if fine:
		good += 1
	else:
		bad += 1
		print("HONG: ", what)


func waits(n: int) -> void:
	for i in n:
		await process_frame


func run() -> void:
	var P := root.get_node("Progress")
	P.keep = false
	P.sound = false
	P.music = false
	P.war.stars = {}
	for i in range(1, 31):
		P.war.stars[str(i)] = 3
	P.war.seen = ["before_10"]
	for id: String in SOUNDS:
		var wav := load("res://assets/audio/%s.wav" % id) as AudioStreamWAV
		ok("am thanh " + id, wav != null and wav.get_length() > 0.4 and wav.get_length() < 2.6)

	# juice: goi du kieu khong loi, ke ca khi nut da mat
	var J: GDScript = load("res://game/core/juice.gd")
	var c := Control.new()
	root.add_child(c)
	for kind: String in ["gold", "gems", "iron", "star", "spark", "paper"]:
		J.burst(c, Vector2.ZERO, kind)
	J.shine(c)
	J.pop(c)
	J.motes(c)
	J.rays(c)
	J.clear(c)
	ok("juice tat khi khong man hinh", c.get_child_count() == 0)
	c.free()

	# canh cong: khong man hinh thi doi canh thang; ten tran dung va khong rong
	var V: GDScript = load("res://game/core/veil.gd")
	var F: GDScript = load("res://game/flail/flail.gd")
	F.mode = ""
	F.current = 7
	ok("bang ten man 7", V._battle()[0] == "MÀN 7" and V._battle()[1] != "")
	F.current = 0
	ok("bang ten vo tan", V._battle()[0] == "VÔ TẬN")
	F.mode = "hunt"
	ok("bang ten san trum", V._battle()[0] == "SĂN TRÙM")
	F.mode = ""
	F.current = 10
	ok("cua khong ban", not V.busy())
	V.go("res://game/flail/flail.tscn")
	await waits(12)
	var g := current_scene
	ok("Veil.go doi duoc canh", g != null and g.scene_file_path.ends_with("flail.tscn"))
	if g == null:
		return finish()

	# ten linh, trum: du bo, viet hoa dau chu
	var v: Node3D = g.view
	for id: String in v.sim.enemy_types:
		var named: String = v.sim.enemy_types[id].get("name", "")
		var fine := named != ""
		for w in named.split(" "):
			fine = fine and w != "" and w[0] == w[0].to_upper()
		ok("ten " + id + ": " + named, fine)

	# kho hinh: goi lien tuc van khong de them nut
	g.set_process(false)
	var fx: Node3D = v.fx
	var had := fx.get_child_count()
	for i in 200:
		fx.play(["clash", "boom", "ring", "lightning", "flare"][i % 5], Vector3.ZERO, 2.0, 0.3)
		fx.burst("sparks", Vector3.ZERO)
	ok("hinh lay tu kho", fx.get_child_count() == had)
	await waits(3)
	fx._process(1.0)
	ok("hinh tu tat", fx._bits.all(func(b: Variant) -> bool: return not b.on))

	# may quay ap sat roi tra dung goc cu, ke ca khi dang lam cham
	for i in 30:
		v.tick(1.0 / 60, 1.0, true)
	var turn: Vector3 = v.camera.rotation
	Engine.time_scale = 0.2
	v.finale(g.sim.an, 0.5)
	for i in 30:
		v.tick(1.0 / 60 * 0.2, 1.0, true)
	ok("may ap sat", v._ko > 0.8 and not v.camera.rotation.is_equal_approx(turn))
	v.popup("ĐỊCH THÁO CHẠY! CHỮ RẤT LÀ DÀI", v.spot(g.sim.an, 2.0), Color.WHITE, 200)
	Engine.time_scale = 1.0
	for i in 180:
		v.tick(1.0 / 60, 1.0, true)
	ok("may tra ve goc cu", v._ko == 0.0 and v.camera.rotation.is_equal_approx(turn))
	v.finale(g.sim.an, 1.0)
	v.finale(g.sim.an, 0.0)
	for i in 180:
		v.tick(1.0 / 60, 1.0, true)
	ok("finale 0 la tra may", v._ko == 0.0)
	# chu bay sat hai mep: nam tron trong man, khong de nhau
	for side: float in [-1.0, 1.0]:
		for w: Array in v._words:            # moi mep kiem rieng: bon chu lon mot luc la da nhieu hon tran that
			if is_instance_valid(w[0]):
				w[0].free()
		for t: Array in [["SẤM TRỐNG!", 200], ["BÃO BĂNG!!", 200], ["−110", 110], ["BỊ GIỮ BÚA! KÉO RA XA!", 130]]:
			v.popup(t[0] + ("" if side < 0.0 else " "), v.spot(Vector2(side * 9.0, g.sim.an.y), 3.0), Color.WHITE, t[1])
		v._keep_words()
		var page: Vector2 = v.get_viewport().get_visible_rect().size
		var boxes: Array[Rect2] = []
		for w: Array in v._words:
			var l: Label3D = w[0]
			var here: Vector2 = v.camera.unproject_position(l.position)
			var dot: float = l.pixel_size * v.camera.unproject_position(l.position + v.camera.global_basis.x).distance_to(here)
			var size: Vector2 = w[2] * dot
			boxes.append(Rect2(here + Vector2(l.offset.x, -l.offset.y) * dot - size * 0.5, size).grow(-3.0))
		ok("chu bay trong man", boxes.size() >= 4 and boxes.all(func(r: Rect2) -> bool: return Rect2(Vector2.ZERO, page).grow(-20.0).encloses(r)))
		var clear := true
		for i in boxes.size():
			for k in i:
				clear = clear and not boxes[i].intersects(boxes[k])
		ok("chu bay khong de nhau", clear)
	finish()


func finish() -> void:
	print("%d dat, %d hong" % [good, bad])
	quit(1 if bad else 0)
