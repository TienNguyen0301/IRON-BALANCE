extends SceneTree
## Giao dien ngoai tran: bo cuc khong tran o moi co man va moi tien trinh, vung bam du lon, nut lui, bam dup, giu cho cuon.
## godot --headless --path . -s tests/test_giaodien.gd

const PAGES := ["home", "map", "chapter", "workshop", "relics", "quests", "feats", "market", "road", "modes", "settings", "crew", "skills", "wear", "offers", "treasury", "arena", "board"]
const POPS := ["level", "endless", "card", "name", "pics", "frames", "relic", "arm", "core", "reward", "short", "leave", "history", "first", "chest", "chest_gold"]
const TAP := 88.0

var good := 0
var bad := 0
var P: Node
var K: GDScript                           ## ui_kit, nap luc chay vi can co Sfx truoc
var m: Control


func _initialize() -> void:
	run.call_deferred()


func ok(yes: bool, text: String) -> void:
	if yes:
		good += 1
	else:
		bad += 1
		print("HONG: ", text)


func wait(n := 3) -> void:
	for i in n:
		await process_frame


## Ba tien trinh: moi choi, giua game, du moi thu voi so that dai.
func state(kind: String) -> void:
	var Meta: GDScript = load("res://game/flail/meta.gd")
	var Crew: GDScript = load("res://game/flail/crew.gd")
	var C: GDScript = load("res://game/flail/campaign.gd")
	P.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": []}
	P.iron = 0
	if kind == "giua":
		for i in range(1, 18):
			P.war.stars[str(i)] = 3 if i < 11 else 2
		P.iron = 640
		P.war.merge({"gems": 95, "xp": 520, "best": 9, "me": {"name": "Tuấn"}, "bag": {"potion": 2}, "duel": {"cups": 840, "top": 860, "won": 21, "lost": 12, "run": 3, "paid": 2}, "worn": ["boots"]})
		P.war.stats = {"kills": 950, "combo": 31, "boss": 3}
	if kind == "du":
		P.war.hard = {}
		for i in range(1, 31):
			P.war.stars[str(i)] = 3
			P.war.hard[str(i)] = 3
		P.iron = 1234567
		P.war.merge({"gems": 7654321, "xp": 99520, "best": 157, "hero": "linh", "heroes": Crew.HEROES.keys(), "outfits": Crew.OUTFITS.keys(), "arms": C.WEAPONS.keys(),
			"me": {"name": "WWWWWMMMMMWWWW", "frame": "legend"}, "bag": {"potion": 222, "keg": 111, "cards": 999}, "worn": ["boots", "flint", "badge"], "skins": Meta.SKINS.keys(),
			"duel": {"cups": 12840, "top": 12860, "won": 2100, "lost": 1200, "run": 33, "paid": 2}})
		P.war.stats = {"kills": 1950000, "combo": 931, "boss": 1003, "blast": 6000}
	Meta.w()


func open(id: String) -> void:
	m._drop(true)
	m.pages.feats = id == "feats"
	m.vault.page = id if id in ["skills", "wear"] else "info"
	match id:
		"feats": m.show_screen("quests")
		"skills", "wear": m.show_screen("crew")
		"level": m._open_level(m._next_level())
		"endless": m._open_endless()
		"card": m.profile.card()
		"name": m.profile.rename()
		"pics", "frames":
			m.profile._tab = id
			m.profile.look()
		"relic": m.pages._relic("boots")
		"arm": m._sell_arm("dragon")
		"core": m._sell_core()
		"reward": m.pages.reward({"iron": 200, "gems": 10, "potion": 1, "core": 2})
		"short": m.vault.short(99999999)
		"chest", "chest_gold": m.pages._chest(id)
		"leave": m._leave()
		"history": m.vault.history()
		"first": m.vault.first()
		_: m.show_screen(id)


## Moi thu phai nam trong be ngang man; chu mot dong khong bi cat; nut du to.
func look(where: String) -> void:
	var from: Node = m._pop if m._pop else m._root
	var wide := m.get_viewport_rect().size.x
	var tall := m.get_viewport_rect().size.y
	var seen := {}
	for c: Control in from.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or c.size.x <= 0.0:
			continue
		var r := c.get_global_rect()
		var what := ""
		if c is Button or c is Label or c is PanelContainer:
			if (r.position.x < -8.0 or r.end.x > wide + 8.0) and c.get_parent().name != "Topbar" and c.get_theme_stylebox("panel" if c is PanelContainer else "normal") != K.kit("topbar"):
				what = "tran ngang (%d..%d)" % [r.position.x, r.end.x]
			elif m._pop and (r.position.y < -8.0 or r.end.y > tall + 8.0) and not _scrolled(c):
				what = "tran doc (%d..%d)" % [r.position.y, r.end.y]
		if what == "" and c is Button and not (c as Button).disabled and minf(r.size.x, r.size.y) < TAP - 0.5:
			what = "nut nho %dx%d" % [r.size.x, r.size.y]
		if what != "" and not seen.has(what):
			seen[what] = true
			ok(false, "%s: %s %s" % [where, what, c.text if "text" in c else c.name])
	good += int(seen.is_empty())


## Phong gia: noi rong moi chu 2, 3 diem (chung mot phan muoi) va cao dong hon, de biet bo cuc con cho hay khong.
func _wide() -> void:
	for id: String in ["_font", "_bold", "_title"]:
		var f: FontVariation = (K.get(id) as Font).duplicate() if K.get(id) is FontVariation else FontVariation.new()
		if f.base_font == null:
			f.base_font = K._plain
		f.spacing_glyph = 3 if id == "_title" else 2
		f.spacing_top += 1
		f.spacing_bottom += 2
		K.set(id, f)
	ThemeDB.fallback_font = K._font


## Chu: khong cat cut, khong xuong dong giua tu, khong lo khoi o chua, khong de len nhau.
func letters(from: Node, where: String) -> void:
	var said := {}
	var spots: Array = []
	for c: Control in from.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or c.size.x <= 0.0 or not (c is Label or c is Button) or String(c.text).strip_edges() == "":
			continue
		var f := c.get_theme_font("font")
		var n := c.get_theme_font_size("font_size")
		var box := c.get_theme_stylebox("normal").get_minimum_size()
		var room := c.size.x - box.x
		var what := ""
		var folds: bool = c.autowrap_mode != TextServer.AUTOWRAP_OFF
		var trims: bool = c.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING      # ten nguoi choi: co y rut gon bang ba cham
		if folds:
			for word: String in String(c.text).replace("\n", " ").split(" ", false):
				if f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x > room + 1.0:
					what = "ngat giua tu '%s' (%d)" % [word, room]
			if c is Label and c.get_line_count() * c.get_line_height() + box.y > c.size.y + 3.0:
				what = "%d dong khong vua o cao %d" % [c.get_line_count(), c.size.y]
		elif not trims:
			for line: String in String(c.text).split("\n"):
				if f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x > room + 1.0:
					what = "dai hon o (%d > %d)" % [f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x, room]
		var dad := c.get_parent() as Control
		var slack := maxf(0.0, (c.size.x - f.get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x) * 0.5) if c is Label and c.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER and c.get_line_count() == 1 else 0.0      # chu canh giua: tinh theo chu that, khong tinh khoang trong cua o
		if what == "" and c is Label and dad and not dad is Container and dad.size.y > 0.0 and dad.size.x > 0.0 and dad != from:
			if c.position.y + c.size.y > dad.size.y + 4.0 and c.position.y < dad.size.y or c.position.x + slack < -4.0 or c.position.x + c.size.x - slack > dad.size.x + 4.0:
				what = "lo khoi o chua %s (%s trong %s)" % [dad.name, Rect2(c.position, c.size), dad.size]
		if c is Label:
			var lines: int = maxi(1, c.get_line_count())
			var wide := minf(room, f.get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x)
			var tall: float = lines * f.get_height(n) * 0.72
			var g := c.get_global_rect()
			var x := g.position.x + (0.0 if c.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT else (g.size.x - wide) * (0.5 if c.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 1.0))
			var y := g.position.y + (0.0 if c.vertical_alignment == VERTICAL_ALIGNMENT_TOP else (g.size.y - tall) * (0.5 if c.vertical_alignment == VERTICAL_ALIGNMENT_CENTER else 1.0))
			var r := Rect2(x, y, wide, tall)
			for o: Array in spots:
				if o[1] == dad and not dad is Container and r.intersects(o[0]) and what == "":
					what = "de len chu '%s'" % o[2]
			spots.append([r, dad, c.text])
		if what != "" and not said.has(what):
			said[what] = true
			ok(false, "%s: '%s' %s" % [where, c.text, what])
	good += int(said.is_empty())


func _scrolled(c: Node) -> bool:
	while c:
		if c is ScrollContainer:
			return true
		c = c.get_parent()
	return false


func run() -> void:
	P = root.get_node("Progress")
	K = load("res://game/core/ui_kit.gd")
	P.keep = false
	P.open_screen = "home"
	ok(K.num(1234567) == "1.234.567" and K.num(999) == "999" and K.num(1000) == "1.000", "dau cham hang nghin")
	ok(K.coin(999999) == "999.999" and K.coin(1239999) == "1,23 Tr" and K.coin(123456789) == "123 Tr", "so tien viet gon: %s" % K.coin(1239999))
	ok(K.step(34) == 36 and K.step(30) == 32 and K.step(23) == 23 and K.step(120) == 120, "thang co chu")
	change_scene_to_file("res://game/menu/menu.tscn")
	await wait(4)
	m = current_scene
	for size: Vector2i in [Vector2i(540, 960), Vector2i(540, 1170), Vector2i(720, 960), Vector2i(541, 960)]:
		root.size = size
		if size.x == 541:                    # luot cuoi: phong rong hon
			_wide()
		K.notch = 90.0 if size.y > 1000 else 0.0
		for kind: String in ["moi", "giua", "du"]:
			state(kind)
			for id: String in PAGES + POPS:
				open(id)
				await wait(3)
				look("%s %dx%d %s" % [id, size.x, size.y, kind])
				letters(m._pop if m._pop else m._root, "%s %dx%d %s" % [id, size.x, size.y, kind])
	root.size = Vector2i(540, 960)
	K.dress()
	K.notch = -1.0
	await _ways()
	await _fight()
	print("%d dat, %d hong" % [good, bad])
	quit(bad)


func _ways() -> void:
	var Campaign: GDScript = load("res://game/flail/campaign.gd")
	# nguoi moi: chi thay nut choi, khong bay uu dai va viec chua lam duoc
	state("moi")
	m._drop(true)
	m.show_screen("home")
	var see := func(id: String) -> Node: return m._root.find_child(id, true, false)
	ok(see.call("Play").text == "CHƠI" and see.call("First") == null and see.call("Side_quests") == null, "nguoi moi thay sanh gon")
	P.war.stars = {"1": 3, "2": 1}
	m.show_screen("home")
	ok(see.call("Play").text == "VÀO TRẬN" and see.call("Side_quests") != null, "qua man 1 thi mo viec ngay")
	ok(see.call("Play").find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with("Màn 3 · ")), "nut choi noi ro man sap danh")
	# moi vung mot canh, moi o trong dai duoi rong bang nhau va khong ho
	for r in 6:
		var n := 1
		while Campaign.region(n) < r:
			n += 1
		P.war.stars = {}
		for i in range(1, maxi(n, 2)):
			P.war.stars[str(i)] = 3
		m.show_screen("home")
		var line: String = Campaign.REGIONS[r].name
		ok(see.call("Play").find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.ends_with(line)), "sanh dung vung " + line)
		ok(m._root.find_children("*", "TextureRect", true, false).any(func(t: TextureRect) -> bool: return t.texture and t.texture.resource_path.contains(String(Campaign.REGIONS[r].bg))), "nen sanh la canh " + line)
	var edge := 0.0
	for id: String in ["shop", "crew", "map", "workshop", "modes"]:
		var b: Button = see.call("Nav_" + id)
		ok(absf(b.position.x - edge) < 1.0 and b.size.y >= 200.0, "o %s lien nhau, bam ca o" % id)
		edge = b.position.x + b.size.x
	ok(absf(edge - m.size.x) < 1.0, "dai duoi phu het be ngang")
	m.show_screen("modes")
	var gold := 0
	for id: String in ["daily", "hunt", "endless"]:
		gold += int((see.call("Mode_" + id) as Button).get_theme_color("font_color") == K.INK)
	ok(gold == 1, "trang che do chi mot nut vang, dang co %d" % gold)
	P.war.stars = {"1": 3, "2": 1}
	m.show_screen("home")
	# nut lui: moi trang ve dung cho, moi bang dong truoc
	for id: String in ["map", "workshop", "relics", "quests", "market", "road", "modes", "settings", "crew", "offers", "treasury", "arena", "board"]:
		m.show_screen(id)
		m.back()
		ok(m.screen == "home" and m._pop == null, "nut lui tu %s ve sanh" % id)
	m.show_screen("chapter")
	m.back()
	ok(m.screen == "map", "nut lui tu vung ve ban do")
	m.show_screen("home")
	for id: String in POPS:
		open(id)
		m.back()
		ok(m._pop == null and m.screen == "home", "nut lui dong bang " + id)
	m.back()
	ok(m._pop != null, "nut lui o sanh hoi truoc khi thoat")
	m.back()
	# bang nao cung co loi ra nhin thay duoc
	for id: String in POPS:
		open(id)
		await wait(2)
		ok(m._pop.find_child("Shut", true, false) != null or m._pop.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text in ["Đóng", "Thôi", "Để sau", "Lấy", "Chơi tiếp"]), "bang %s co nut dong" % id)
	# bam ra ngoai: cu bam thu hai cua bam dup khong dong bang, bam sau do thi dong
	m._drop(true)
	open("relic")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	m._pop.gui_input.emit(tap)
	ok(m._pop != null, "bam dup khong dong mat bang vua mo")
	m._born -= 1000
	m._pop.gui_input.emit(tap)
	ok(m._pop == null, "bam ra ngoai thi dong bang")
	# bang cao hon man thi thu lai, khong mat nut nao
	var pv: VBoxContainer = m._popup()
	for k in 40:
		pv.add_child(K.label("Dòng %d" % k, 42))
	await wait(3)
	var pr: Rect2 = pv.get_global_rect()
	ok(pv.size.y > 1920.0 and pr.position.y >= 0.0 and pr.end.y <= 1920.0, "bang noi cao tu thu vao man: %s" % pr)
	m._drop(true)
	# mua xong van dung cho dang xem
	P.iron = 5000
	m.show_screen("workshop")
	await wait(3)
	m._list.scroll_vertical = 400
	await wait(1)
	var at: int = m._list.scroll_vertical
	(see.call("Buy_power") as Button).pressed.emit()
	await wait(3)
	ok(at > 0 and m._list.scroll_vertical == at, "mua xong khong nhay ve dau trang (%d, %d)" % [at, m._list.scroll_vertical])
	m.show_screen("home")
	m.show_screen("workshop")
	await wait(3)
	ok(m._list.scroll_vertical == 0, "vao lai trang thi tu dau")
	# khoa va thieu tien deu tra loi khi bam
	m.show_screen("map")
	(see.call("Region_5") as Button).pressed.emit()
	ok(m.screen == "map" and is_instance_valid(m._word), "vung khoa noi cach mo")
	m._region = 0
	m.show_screen("chapter")
	(see.call("Level_5") as BaseButton).pressed.emit()
	ok(m._pop == null, "man khoa khong mo bang")
	# qua dang bay ma doi trang thi so van du
	m.pages.reward({"iron": 200})
	m._close_pop()
	await wait(4)
	m.show_screen("map")
	ok(int(m.pending.get("iron", 0)) == 0 and m.fly._live.is_empty(), "doi trang thi qua dang bay vao so ngay")
	# do hoa
	m.show_screen("settings")
	(see.call("Gfx_3") as Button).pressed.emit()
	ok(m.Gfx.level == 3, "chon muc do hoa")
	# dang chieu quang cao thi nut lui khong lam menu phia sau lui theo
	var ads: GDScript = load("res://game/core/ads.gd")
	m.show_screen("map")
	ads._live = ads.new()
	m.back()
	ok(m.screen == "map", "dang chieu quang cao thi nut lui dung yen")
	ads._live.free()
	ads._live = null
	m.back()
	ok(m.screen == "home", "het quang cao thi nut lui chay lai")
	# phan qua ngay lan hai: chi hien khi da lay phan dau, lay xong thi het
	state("giua")
	m.show_screen("market")
	ok(see.call("Gift_more") == null, "chua lay qua ngay thi chua co phan them")
	m.Meta.deal_buy(0)
	m.show_screen("market")
	var more: Button = see.call("Gift_more")
	ok(more != null, "lay qua ngay roi thi co phan them")
	if more:
		more.pressed.emit()
		await wait(4)
		ok("d0x" in m.Meta.day().got and see.call("Gift_more") == null, "phan them chi nhan mot lan")
	# vao tran hai lan lien
	m._play(1)
	m._play(5)
	ok((load("res://game/flail/flail.gd") as GDScript).current == 1, "bam dup chi vao mot tran")
	m.back()
	await wait(4)


## Bang trong tran: tam dung, chon the, thang, thua, dung day; ca phong thuong va phong rong.
func _fight() -> void:
	var F: GDScript = load("res://game/flail/flail.gd")
	var C: GDScript = load("res://game/flail/campaign.gd")
	for broad: bool in [false, true]:
		if broad:
			_wide()
		for size: Vector2i in [Vector2i(540, 960), Vector2i(540, 1170)]:
			root.size = size
			state("du")
			P.war.seen = C.story().keys()
			for foe: String in F.FIRST:
				P.war.seen.append("foe_" + foe)
			for id: String in ["pause", "cards", "win", "lose", "rise"]:
				F.current = 30
				F.mode = ""
				F.hard = false
				change_scene_to_file("res://game/flail/flail.tscn")
				await wait(110)              # qua doan mo man
				var g := current_scene
				var s: Object = g.sim
				match id:
					"pause": g.pause()
					"cards":
						s.cards.assign(s.data.cards.keys().slice(0, 3))
						g.hud.show_cards(s.cards, s.data.cards)
						g._paused = true
					"win", "lose":
						g._ended = true
						s.iron = 8600
						s.phase = s.Phase.WON if id == "win" else s.Phase.LOST
						g._result(id == "win")
					"rise":
						g._ended = true
						s.life = 0
						g._offer_rise()
				await wait(4)
				var where := "tran %s %dx%d%s" % [id, size.x, size.y, " phong rong" if broad else ""]
				ok(g.hud._modal != null, where + " co bang")
				if g.hud._modal:
					letters(g.hud._modal, where)
					for b: Button in g.hud._modal.find_children("*", "Button", true, false):
						var r := b.get_global_rect()
						ok(r.position.x >= -1.0 and r.end.x <= 1081.0 and r.position.y >= -1.0 and r.end.y <= size.y * 2.0 + 1.0, "%s: nut '%s' ra ngoai man %s" % [where, b.text, r])
			# bang qua cao, co va khong co tranh nen: phai tu thu vao trong man
			for back: String in ["", "bg_win"]:
				var rows: Array[Control] = []
				for k in 24:
					rows.append(K.label("Dòng %d" % k, 42))
				var hud: Node = current_scene.hud
				hud.modal("BẢNG CAO", K.AMBER, rows, [["Một", func() -> void: pass, true], ["Hai", func() -> void: pass, false]], back)
				await wait(3)
				var box: Control = hud._modal.find_children("*", "VBoxContainer", true, false)[0]
				var r := box.get_global_rect()
				ok(box.size.y > size.y * 1.4 and r.position.y >= size.y * 2.0 * (0.31 if back != "" else 0.0) - 1.0 and r.end.y <= size.y * 2.0 + 1.0, "bang cao %d tu thu vao man %s: %s" % [box.size.y, back, r])
	K.dress()
