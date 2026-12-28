extends SceneTree
## Khi bam loan: bam that vao moi nut o sanh va trong tran, bat SCRIPT ERROR, cho ket, tien am.
## bash tools/godot.sh --headless --fixed-fps 60 --path . -s tests/tools/monkey.gd -- HAT_GIONG SO_LAN fresh|mid|full [log] [only=menu|battle|duel]
## Bo --headless va them --resolution 540x960 thi thu ca man che, quang cao, hinh.
class Cap extends Logger:
	var seen := {}                       ## loi -> so lan
	var trail: Array = []
	var lock := Mutex.new()
	var clean := RegEx.create_from_string("(?<=@)[0-9]+|0x[0-9a-f]+|(?<=#)[0-9]{4,}")
	func _log_error(fn: String, file: String, line: int, code: String, why: String, _n: bool, kind: int, traces: Array[ScriptBacktrace]) -> void:
		if "leaked" in why + code or "still in use" in why + code: return
		var at := ""
		for t in traces:
			for i in mini(4, t.get_frame_count()):
				at += " < %s:%d %s" % [t.get_frame_file(i).get_file(), t.get_frame_line(i), t.get_frame_function(i)]
		var id := "%s %s%s" % [["ERR", "WARN", "SCRIPT", "SHADER"][kind], why if why != "" else code, at if at != "" else " @ %s:%d %s" % [file.get_file(), line, fn]]
		id = clean.sub(id, "#", true)
		lock.lock()
		if not seen.has(id): seen[id] = [0, trail.slice(-7)]
		seen[id][0] += 1
		lock.unlock()

const MIN_FRAMES := 2
var P: Node
var U: Node
var cap := Cap.new()
var rng := RandomNumberGenerator.new()
var log_on := false
var only := ""
var Meta: GDScript
var Shop: GDScript
var Bot: GDScript
var Ads: GDScript
var ad_seen := 0
var low_from := 0
var was_ad := false
var still := 0
var found := {}                          ## cho ket / so sai -> [so lan, vet]
var been := {}                           ## man hinh -> so lan
var hit := {}                            ## nut -> so lan
var idle := 0
var last_tick := -1
var ended := {}

func _initialize() -> void: run.call_deferred()

func note(what: String) -> void:
	cap.trail.append(what)
	if cap.trail.size() > 40: cap.trail.pop_front()
	if log_on: print("  ", what)

func bad(what: String) -> void:
	if not found.has(what): found[what] = [0, cap.trail.slice(-7)]
	found[what][0] += 1

func setup(kind: String) -> void:
	P.keep = false; P.sound = true; P.music = true
	P.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": []}; P.iron = 0; P.stars = {}
	if kind != "fresh" and kind != "la":
		var top := 17 if kind == "mid" else 30
		for i in range(1, top + 1): P.war.stars[str(i)] = 3 if kind == "full" or i < 11 else 2
		P.iron = 640 if kind == "mid" else 90000
		P.war.gems = 95 if kind == "mid" else 9000
		P.war.xp = 520 if kind == "mid" else 9000
		P.war.best = 9 if kind == "mid" else 40
		P.war.up = {"power": 2}; P.war.weapon = "gear"
		P.war.duel = {"cups": 840 if kind == "mid" else 3000, "top": 860 if kind == "mid" else 3100, "won": 21, "lost": 12, "run": 3, "paid": 2 if kind == "mid" else 5}
		P.war.stats = {"kills": 950, "blast": 60, "combo": 31, "boss": 3}; P.war.worn = ["boots", "flint"]
		P.war.bag = {"potion": 2, "core": 30 if kind == "full" else 3}; P.war.skins = ["fire"]; P.war.skin = "fire"
		if kind == "full":
			P.war.hard = {}
			for i in range(1, 24): P.war.hard[str(i)] = 3
			P.war.skill_xp = {"an": 900, "linh": 900}
	if kind == "la":                     # ban luu co ma la: ban cu da bo, hoac ban moi hon them vao; di qua cho doc that
		P.load_from({"schemaVersion": 2, "iron": 700, "war": {"stars": {"1": 3, "2": 2, "3": 1, "77": 3, "x": 2}, "up": {"power": 99, "wings": 3}, "weapon": "banana", "best": 9, "gems": 300, "worn": ["khong", "boots"], "skins": ["cu"], "skin": "cu",
			"bag": {"potion": 2, "trung": 4}, "stats": {"kills": 9}, "hero": "ai_do", "heroes": ["ai_do", "linh"], "outfit": "mat", "outfits": ["mat"], "forge": {"banana": 40, "hammer": 80}, "arms": ["banana"],
			"skills": {"an_0": 1, "ai_0": 1}, "skill_xp": {"an": 900, "ai_do": 50}, "claimed": ["r1", "zz"], "me": {"name": "A", "pic": "zz", "frame": "zz"},
			"day": {"id": P.today(), "q": ["bo_roi", "kills"], "n": {}, "got": ["zz"]}, "ads": {"day": P.today(), "seen": {"cho_la": 3}},
			"orders": [{"id": "1", "sku": "bo_ban", "state": "paid", "price": 1000, "at": 5}, {"id": "2", "sku": "bo_ban", "state": "given", "price": 1000, "at": 5}], "duel": {"cups": 99999, "top": 99999, "paid": 40}, "hunt": {"week": 1, "down": 90, "top": 90}}}, true)
	P.open_screen = "home"

func press(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at
		root.push_input(e, true)
		if down: await process_frame

func swipe(a: Vector2, b: Vector2, n := 6) -> void:
	var e := InputEventScreenTouch.new(); e.pressed = true; e.position = a; e.index = 0
	root.push_input(e, true)
	for i in n:
		var d := InputEventScreenDrag.new(); d.index = 0; d.position = a.lerp(b, (i + 1.0) / n); d.relative = (b - a) / n
		root.push_input(d, true)
		await process_frame
	var u := InputEventScreenTouch.new(); u.pressed = false; u.position = b; u.index = 0
	root.push_input(u, true)

func buttons() -> Array:
	var out := []
	var from: Node = Ads._live if Ads.on() else root
	var see := root.get_visible_rect()
	for b: Node in from.find_children("*", "BaseButton", true, false):
		if not (b as BaseButton).is_visible_in_tree() or (b as BaseButton).disabled or b.is_queued_for_deletion(): continue
		var r := (b as Control).get_global_rect()
		var p := b.get_parent()
		while p and p is Control:
			if p is ScrollContainer: r = r.intersection((p as Control).get_global_rect())
			p = p.get_parent()
		if r.size.x > 8 and r.size.y > 8 and see.has_point(r.get_center()): out.append([b, r.get_center()])
	return out

func name_of(b: Node) -> String:
	var t := String(b.get("text")) if b is Button else ""
	if t == "":
		for l: Node in b.find_children("*", "Label", true, false):
			t = (l as Label).text; break
	return "%s|%s" % [String(b.name) if not String(b.name).begins_with("@") else "", t.left(24)]

func place() -> String:
	var s := current_scene
	if s == null: return "?"
	if Ads.on(): return "quangcao " + String(s.name)
	if s.get("screen") != null and s.get("vault") != null: return "menu:" + String(s.screen) + ("+bang" if s._pop else "")
	if s.get("duel") != null: return "duel:%d" % int(s.going) + ("+bang" if s.hud and s.hud._modal else "")
	if s.get("sim") != null: return "tran:%s%d.%d" % [s.mode, s.current, s.sim.phase] + ("+bang" if s.hud and s.hud._modal else "")
	return s.name

func check() -> void:
	if P.iron < 0: bad("Sat am %d o %s" % [P.iron, place()])
	if int(P.war.get("gems", 0)) < 0: bad("Pha Le am o " + place())
	for k in P.war.get("bag", {}):
		if int(P.war.bag[k]) < 0: bad("bag am " + k)
	var pl := place()
	if pl.begins_with("menu") and Engine.time_scale != 1.0: bad("time_scale %.2f con lai o sanh" % Engine.time_scale)
	if pl.begins_with("menu") and paused: bad("cay canh bi dung o sanh")
	var ad: bool = Ads.on()
	if ad: low_from = Time.get_ticks_msec()
	if ad and not was_ad: ad_seen += 1
	was_ad = ad
	if not ad:
		if paused: bad("cay canh con dung sau quang cao, o " + pl)
		if root.disable_3d: bad("hinh 3D con tat sau quang cao, o " + pl)
		var x := root.get_node("Sfx")
		if x._duck or x._low >= -0.5: low_from = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - low_from > 1500: bad("nhac con nho sau quang cao, o " + pl)
		if pl.begins_with("menu") and x._duck: bad("nhac bi ha nho o sanh: " + pl)
	var packs: Dictionary = {}
	for o in P.war.get("orders", []):
		if o.state == "given": packs[o.sku] = packs.get(o.sku, 0) + 1
	for k in packs:
		if packs[k] > 1 and Shop.PACKS.get(k, {}).get("once", false): bad("goi mua mot lan ma giao %d lan: %s" % [packs[k], k])
	for k in P.war.get("ads", {}).get("seen", {}):
		ended[k] = maxi(ended.get(k, 0), int(P.war.ads.seen[k]))
	if rng.randf() < 0.01: P.war.ads = {}
	if rng.randf() < 0.002: P.war.orders = []; P.war.outfits = []
	# ket: khong nut nao bam duoc va luat khong chay
	var tick := -1
	var s := current_scene
	if s and s.get("sim") != null: tick = s.sim.tick
	elif s and s.get("duel") != null: tick = roundi(s.duel.clock * 60.0)
	if buttons().size() > 0 and pl.find("tran:") < 0 and pl.find("duel:") < 0 or tick != last_tick: idle = 0
	elif pl.contains("+bang") and buttons().size() > 0: idle = 0
	else: idle += 1
	if idle == 0: still = Time.get_ticks_msec()
	last_tick = tick
	if idle >= 500 and Time.get_ticks_msec() - still > 5000:                      # khoang 40 giay
		bad("KET o %s: khong co gi chay, nut: %s, story %s" % [pl, buttons().map(func(o): return name_of(o[0])), s.get("story") if s else null])
		P.open_screen = "home"
		change_scene_to_file("res://game/menu/menu.tscn")
		idle = 0
		for i in 5: await process_frame

func act() -> void:
	var s := current_scene
	if s == null: return
	var pl := place()
	been[pl.get_slice(".", 0)] = been.get(pl.get_slice(".", 0), 0) + 1
	var size := root.get_visible_rect().size
	var in_fight := pl.begins_with("tran") or pl.begins_with("duel")
	var r := rng.randf()
	if in_fight and not pl.contains("+bang") and s.get("story") == null and r < 0.93:
		if s.get("sim") != null:
			var sim = s.sim
			if s.hud.guide > 0.0:
				s._pending += Vector2.from_angle(sim.tick * 0.17) * 0.3
				for q in 20: await swipe(size * 0.5, size * 0.5 + Vector2.from_angle(q * 0.8) * 200.0, 2)
			for q in rng.randi_range(5, 40):
				if s != current_scene or not is_instance_valid(s) or sim.phase != 0 or s._busy(): break
				Bot.act(sim, "good")
				await process_frame
			var c := rng.randf()
			if c < 0.06: sim.life = 1; note("con 1 mau")
			elif c < 0.13:
				for b in sim.balls: b.set("power", 9999.0)
				sim.kit.power = float(sim.kit.get("power", 1.0)) * 30.0; note("bua cuc manh")
			elif c < 0.25: s.slam()
			elif c < 0.28 and sim.phase == 0:
				for f in sim.foes: f.hp = minf(f.hp, 1.0)
			elif c < 0.34: await swipe(Vector2(rng.randf() * size.x, rng.randf() * size.y), Vector2(rng.randf() * size.x, rng.randf() * size.y))
		else:
			var d = s.duel
			await swipe(Vector2(rng.randf() * size.x, rng.randf() * size.y), Vector2(rng.randf() * size.x, rng.randf() * size.y), rng.randi_range(2, 14))
			if rng.randf() < 0.05 and is_instance_valid(s) and s.going:
				note("mot ben con 1 mau"); (d.a if rng.randf() < 0.5 else d.b).s.life = 1
			elif rng.randf() < 0.1 and is_instance_valid(s) and s.going: s.fury()
		return
	if Ads.on() and rng.randf() < 0.75:      # xem het, phan con lai thi bam loan nhu thuong
		if rng.randf() < 0.3 and not Ads._live._hold: Ads._live._left = 0.0
		await process_frame
		if not Ads.on() or not Ads._live._over: return
	var list := buttons()
	if r < 0.06:
		if pl != "menu:home":
			note("[%s] nut lui" % pl)
			back(root)
	elif r < 0.09:
		note("[%s] an ung dung" % pl)
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		for i in rng.randi_range(1, 20): await process_frame
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	elif r < 0.17:
		var at := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		note("[%s] cham bua %s" % [pl, at.round()])
		await press(at)
	elif r < 0.22:
		note("[%s] keo bua" % pl)
		await swipe(Vector2(rng.randf() * size.x, rng.randf() * size.y), Vector2(rng.randf() * size.x, rng.randf() * size.y))
	elif r < 0.27:
		for c: Node in root.find_children("*", "ScrollContainer", true, false):
			(c as ScrollContainer).scroll_vertical = rng.randi_range(0, 4000)
		for t: Node in root.find_children("*", "LineEdit", true, false):
			(t as LineEdit).text = ["", "   ", "An", "Người chơi tên rất rất dài 1234567890", "<b>\"'\\", "😀😀"][rng.randi() % 6]
			(t as LineEdit).text_submitted.emit((t as LineEdit).text)
	elif not list.is_empty():
		# uu tien nut it bam
		var best: Array = list[rng.randi() % list.size()]
		for k in 2:
			var o: Array = list[rng.randi() % list.size()]
			if hit.get(pl + name_of(o[0]), 0) < hit.get(pl + name_of(best[0]), 0): best = o
		var id := name_of(best[0])
		if rng.randf() < 0.5:                # quang cao it khi gap nen gap thi hay bam hon
			for o: Array in list:
				var t := name_of(o[0]).to_lower()
				if "quảng cáo" in t or "take|" in t: best = o; id = name_of(o[0])
		hit[pl + id] = hit.get(pl + id, 0) + 1
		note("[%s] bam %s" % [pl, id])
		await press(best[1])
		if rng.randf() < 0.15: await press(best[1])      # bam dup
	else:
		await process_frame

## Dung cach Window cua Godot gui nut lui tren Android (khong khoa nut cha nhu propagate_notification).
func back(n: Node) -> void:
	n.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	var i := 0
	while is_instance_valid(n) and i < n.get_child_count():
		back(n.get_child(i))
		i += 1

## Tu dau cung phai lui ve sanh duoc trong 8 lan bam lui.
func escape() -> void:
	var s := current_scene
	if s == null or not place().begins_with("menu") or load("res://game/core/veil.gd").busy(): return
	for i in 8:
		if Ads.on() or place() == "menu:home" or not place().begins_with("menu"): return
		s.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		for k in 3: await process_frame
	for k in 90: await process_frame      # co the dang doi canh
	if place() == "menu:home" or not place().begins_with("menu"): return
	bad("khong lui ve sanh duoc tu " + place())

func run() -> void:
	P = root.get_node("Progress"); U = root.get_node("Updater")
	OS.add_logger(cap)
	Meta = load("res://game/flail/meta.gd"); Shop = load("res://game/flail/shop.gd"); Bot = load("res://tests/flail_bot.gd"); Ads = load("res://game/core/ads.gd")
	var a := OS.get_cmdline_user_args()
	rng.seed = int(a[0]); seed(int(a[0]))
	var many := int(a[1])
	log_on = "log" in a
	for x in a:
		if x.begins_with("only="): only = x.trim_prefix("only=")
	setup(a[2])
	change_scene_to_file("res://game/menu/menu.tscn")
	for i in 5: await process_frame
	var t0 := Time.get_ticks_msec()
	var done := 0
	var limit := 100000
	for x in a:
		if x.begins_with("sec="): limit = int(x.trim_prefix("sec=")) * 1000
	var nodes := []
	for n in many:
		done = n
		if Time.get_ticks_msec() - t0 > limit: break
		await act()
		for i in rng.randi_range(MIN_FRAMES, 10): await process_frame
		await check()
		if n % 60 == 59: await escape()
		if n % 200 == 199:
			if only == "battle" and place().begins_with("menu"): current_scene._play([1, 3, 6, 10, 13, 18, 22, 27, 30, 0][rng.randi() % 10], ["", "", "daily", "hunt"][rng.randi() % 4]) if a[2] != "fresh" else current_scene._play(1)
			if only == "duel" and place().begins_with("menu"): change_scene_to_file("res://game/flail/duel.tscn")
		if place() == "menu:home" and n % 50 == 0: nodes.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	for i in 60: await process_frame      # canh dang doi thi doi cho xong
	if Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) > 0:
		for id in Node.get_orphan_node_ids():
			var o := instance_from_id(id) as Node
			if o and o.get_parent() == null: print("MO COI: ", o.name, " ", o.get_class(), " ", o.get_script().resource_path if o.get_script() else "", " con ", o.get_child_count())
	print("== khi %s: %d lan bam, %.0f giay, %d nut khac nhau" % [" ".join(a), done + 1, (Time.get_ticks_msec() - t0) / 1000.0, hit.size()])
	print("man da qua: ", been)
	print("quang cao da mo: ", ad_seen, "  duoc thuong: ", ended)
	print("so node o sanh: ", nodes.slice(-6), "  mo coi: ", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for k in found: print("LOI x%d %s\n      vet: %s" % [found[k][0], k, " > ".join(found[k][1])])
	for k in cap.seen: print("%s x%d\n      vet: %s" % [k, cap.seen[k][0], " > ".join(cap.seen[k][1])])
	print("%d loi" % (found.size() + cap.seen.size()))
	quit()
