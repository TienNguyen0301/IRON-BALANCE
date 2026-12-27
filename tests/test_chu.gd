extends SceneTree
## May do tran chu: mo moi trang, bang noi, tran, dau hang roi do tung chu dang thay, ca chu ve tay bang draw_string.
##   godot --headless --path . -s tests/test_chu.gd [-- --part=menu|crew|battle|duel|ads|story] [--co=540x960] [--muc=moi|giua|du] [--rong=1.1] [--soi]
## HONG gom: trang, duong dan node, chu, can va co. --rong keo ngang phong de thu truoc phong khac; --soi in moi chu da do.

const PAGES := ["home", "map", "workshop", "relics", "quests", "feats", "market", "road", "modes", "settings", "offers", "treasury", "arena", "board"]
const POPS := ["endless", "card", "name", "pics", "frames", "core", "reward", "short", "leave", "history", "first"]
const SLACK := 2.0

static var drawn := {}                   ## chu ve tay: ma vat ve -> [khung hinh, [[o chu, can, co, chu, bi cat]]]

var good := 0
var bad := 0
var told := {}
var P: Node
var K: GDScript
var m: Control
var part := ""
var only := ""
var level := ""
var wide := 1.0
var loud := false
var silent := false
var where := ""


func _initialize() -> void:
	run.call_deferred()


func ok(yes: bool, text: String) -> void:
	if yes:
		good += 1
	else:
		bad += 1
		if not silent:
			print("HONG: ", text)


func wait(n := 3) -> void:
	for i in n:
		await process_frame


# --- nghe len chu ve tay: thay draw_string trong ma bang ham duoi day, chi trong lan chay nay
static func line(on: CanvasItem, f: Font, at: Vector2, text: String, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, size := 16, color := Color.WHITE, a := 3, b := 0, c := 0) -> void:
	on.draw_string(f, at, text, align, width, size, color, a, b, c)
	if text == "" or color.a < 0.05:
		return
	var need := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := at.x
	if width > 0.0 and need < width:
		x += (width - need) * (0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0 if align == HORIZONTAL_ALIGNMENT_RIGHT else 0.0)
	_keep(on, Rect2(x, at.y - f.get_ascent(size), need if width <= 0.0 else minf(need, width), f.get_height(size)), need, width if width > 0.0 else INF, text, need > width + 0.5 if width > 0.0 else false)


static func lines(on: CanvasItem, f: Font, at: Vector2, text: String, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, size := 16, most := -1, color := Color.WHITE) -> void:
	on.draw_multiline_string(f, at, text, align, width, size, most, color)
	if text == "" or color.a < 0.05:
		return
	var all := f.get_multiline_string_size(text, align, width, size)
	var seen := f.get_multiline_string_size(text, align, width, size, most)
	_keep(on, Rect2(at - Vector2(0, f.get_ascent(size)), seen), all.y, seen.y, text, all.y > seen.y + 0.5)


static func _keep(on: CanvasItem, r: Rect2, need: float, have: float, text: String, cut: bool) -> void:
	var id := on.get_instance_id()
	var now := Engine.get_process_frames()
	if not drawn.has(id) or drawn[id][0] != now:      # chi giu lan ve cuoi
		drawn[id] = [now, []]
	drawn[id][1].append([r, need, have, text, cut])


## Phai goi truoc khi dung canh nao co chu ve tay.
func _listen() -> void:
	var find := RegEx.create_from_string("([\\w\\.]+)\\.draw_(multiline_)?string\\(")
	for path: String in ["res://game/battle/battle_hud.gd", "res://game/flail/flail_hud.gd", "res://game/flail/duel_hud.gd", "res://game/menu/menu.gd"]:
		var s := load(path) as GDScript
		var code := s.source_code
		for hit: RegExMatch in find.search_all(code):
			code = code.replace(hit.get_string(), "(load(\"res://tests/test_chu.gd\") as GDScript).%s(%s, " % ["lines" if hit.get_string(2) != "" else "line", hit.get_string(1)])
		if code == s.source_code:
			continue
		s.source_code = code
		ok(s.reload(true) == OK, "khong nghe len duoc chu ve tay cua " + path)


# --- do mot man hinh
func _shown(c: CanvasItem) -> bool:
	if not c.is_visible_in_tree():
		return false
	var a := c.self_modulate.a
	var n: Node = c
	while n is CanvasItem:
		a *= (n as CanvasItem).modulate.a
		n = n.get_parent()
	return a > 0.05


## Phan nhin thay duoc: cat theo moi khung cha co cat. Tra ve them khung cat ngang chu neu co.
func _window(c: Control, r: Rect2) -> Array:
	var eye := r
	var by := ""
	var n := c.get_parent()
	while n:
		if n is Control and ((n as Control).clip_contents or n is ScrollContainer):
			var box: Rect2 = (n as Control).get_global_transform_with_canvas() * Rect2(Vector2.ZERO, n.size)
			var scroll := n as ScrollContainer
			if r.position.x < box.position.x - SLACK or r.end.x > box.end.x + SLACK:
				if scroll == null or scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
					by = "khung %s cat ngang" % n.name
			if scroll == null and (r.position.y < box.position.y - SLACK or r.end.y > box.end.y + SLACK):
				by = "khung %s cat doc" % n.name
			eye = eye.intersection(box)
		n = n.get_parent()
	return [eye, by]


func _scrolls(c: Node) -> Vector2i:
	var out := Vector2i.ZERO
	while c:
		if c is ScrollContainer:
			out.x |= int(c.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED)
			out.y |= int(c.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED)
		c = c.get_parent()
	return out


## Khung co vien hay nen gan nhat boc chu nay.
func _frame(c: Control) -> Control:
	var n := c.get_parent()
	while n is Control:
		if n is TextureButton:                # the ve tay: chu nam trong hai o cua tranh, o duoi ket thuc truoc vien 58 diem
			return n
		if n is PanelContainer or n is Panel or n is Button:
			var s: StyleBox = n.get_theme_stylebox("normal" if n is Button else "panel")
			return n if not s is StyleBoxEmpty else null
		n = n.get_parent()
	return null


## Bo phan tren va duoi cua dong, chi con than chu.
func _core(r: Rect2, one: float) -> Rect2:
	return Rect2(r.position.x, r.position.y + one * 0.2, r.size.x, maxf(4.0, r.size.y - one * 0.38))


func _label(l: Label) -> Array:
	var f := l.get_theme_font("font")
	var size := l.get_theme_font_size("font_size")
	var text := l.text.to_upper() if l.uppercase else l.text
	var r := Rect2()
	var wrong := ""
	var row := -1.0
	var gone := 0
	var need := 0.0
	var have := l.size.x - l.get_theme_stylebox("normal").get_minimum_size().x
	for i in text.length():
		if text[i] in [" ", "\n", "\t"]:
			row = -1.0
			continue
		var c := l.get_character_bounds(i)
		if c.size.x <= 0.0 or c.size.y <= 0.0:
			gone += 1
			continue
		if row >= 0.0 and absf(c.position.y - row) > 4.0:
			wrong = "xuong dong giua tu"
		row = c.position.y
		r = c if r.size == Vector2.ZERO else r.merge(c)
	for w: String in text.split("\n" if l.autowrap_mode == TextServer.AUTOWRAP_OFF else " "):
		need = maxf(need, f.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	if l.get_visible_line_count() < l.get_line_count() or gone > 0 and l.visible_characters < 0:
		wrong = "dong bi giau (%d/%d dong)" % [l.get_visible_line_count(), l.get_line_count()]
	elif need > have + 1.0:
		wrong = "chu bi cat" if l.clip_text or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING else "chu rong hon khung"
	elif r.end.y > l.size.y + 4.0 or r.position.y < -4.0:
		wrong = "chu cao hon khung"
		need = r.size.y
		have = l.size.y
	if l.clip_text or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:      # phan bi cat khong hien nen khong de len ai
		r = r.intersection(Rect2(Vector2.ZERO, l.size))
	return [r, need, have, text, wrong, f.get_height(size)]


func _button(b: Button) -> Array:
	var f := b.get_theme_font("font")
	var size := b.get_theme_font_size("font_size")
	var s := b.get_theme_stylebox("normal")
	var inside := Rect2(Vector2(s.get_margin(SIDE_LEFT), s.get_margin(SIDE_TOP)), b.size - s.get_minimum_size())
	var need := f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	if b.autowrap_mode != TextServer.AUTOWRAP_OFF:
		need = f.get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, inside.size.x, size)
	elif b.icon and not b.expand_icon and b.icon_alignment != HORIZONTAL_ALIGNMENT_CENTER:
		var take := b.icon.get_width() + b.get_theme_constant("h_separation")
		inside.size.x -= take
		inside.position.x += take if b.icon_alignment == HORIZONTAL_ALIGNMENT_LEFT else 0
	var at := inside.position + (inside.size - need) * 0.5
	if b.alignment == HORIZONTAL_ALIGNMENT_LEFT:
		at.x = inside.position.x
	if b.icon and b.vertical_icon_alignment == VERTICAL_ALIGNMENT_TOP:
		at.y = inside.end.y - need.y
	return [Rect2(at, need), need.x, inside.size.x, b.text, "chu rong hon nut" if need.x > inside.size.x + 1.0 else "", f.get_height(size)]


## Duong dan ngan: bon tang cuoi, bo ten tu sinh.
func _path(c: Node) -> String:
	var out: PackedStringArray = []
	while c and c != root and out.size() < 5:
		var n := String(c.name)
		out.insert(0, n if not n.begins_with("@") else n.get_slice("@", 1))
		c = c.get_parent()
	return "/".join(out)


func say(what: String, c: Node, text: String, need := 0.0, have := 0.0) -> void:
	var key := "%s|%s|%s" % [where.get_slice(" ", 0), what.get_slice(" (", 0), text]
	if told.has(key):                     # cung mot chu o cung mot trang thi bao mot lan
		return
	told[key] = true
	ok(false, "[%s] %s: \"%s\"%s  @ %s" % [where, what, text.replace("\n", " / "), "  can %d, co %d" % [need, have] if need > 0.0 else "", _path(c)])


func look(name_of: String, tops: Array = []) -> void:
	where = name_of
	var from: Array = tops if not tops.is_empty() else [current_scene]
	var had := bad
	# ve lai het de nghe chu ve tay cua dung luc nay
	drawn.clear()
	for t: Node in from:
		for c: Node in [t] + t.find_children("*", "CanvasItem", true, false):
			if c is CanvasItem and c.is_visible_in_tree():
				(c as CanvasItem).queue_redraw()
	await wait(2)
	var screen := root.get_visible_rect().size
	var all := []                        # [o chu tren man, chu, node]
	for t: Node in from:
		if not is_instance_valid(t):
			continue
		for c: Node in [t] + t.find_children("*", "Control", true, false):
			if not c is Control or not _shown(c):
				continue
			var found := []
			if c is Label and c.text.strip_edges() != "":
				found.append(_label(c))
			elif c is Button and c.text != "" and c.get_theme_color("font_color").a > 0.05:
				found.append(_button(c))
			elif c is RichTextLabel and c.text != "":
				found.append([Rect2(Vector2.ZERO, Vector2(c.get_content_width(), c.get_content_height())), c.get_content_height(), c.size.y, c.get_parsed_text(), "chu cao hon khung" if c.get_content_height() > c.size.y + 2.0 and not c.scroll_active else "", 40.0])
			for d: Array in drawn.get(c.get_instance_id(), [0, []])[1]:
				found.append([d[0], d[1], d[2], d[3], "chu ve tay bi cat" if d[4] else "", 0.0])
			for i in found.size():
				_judge(c, found[i], screen, all, found[i][5] == 0.0)
	for i in all.size():
		for j in range(i + 1, all.size()):
			var x: Rect2 = all[i][0].intersection(all[j][0])
			if x.size.x > 6.0 and x.size.y > 6.0 and not _covered(all[i][2], all[j][2], x):
				say("hai chu de nhau", all[j][2], "%s | %s" % [all[i][1], all[j][1]])
	good += int(bad == had)


func _judge(c: Control, d: Array, screen: Vector2, all: Array, hand: bool) -> void:
	var to := c.get_global_transform_with_canvas()
	var one: float = d[5] if d[5] > 0.0 else (d[0] as Rect2).size.y
	var r: Rect2 = to * _core(d[0], one)
	if loud:
		print("   ", where, " ", r, " ", d[3])
	if d[4] != "":
		say(d[4], c, d[3], d[1], d[2])
	var free := _scrolls(c)
	if not free.x and (r.position.x < -SLACK or r.end.x > screen.x + SLACK):
		say("tran ngang man hinh", c, d[3], r.end.x if r.end.x > screen.x else -r.position.x, screen.x)
	elif not free.y and (r.position.y < -SLACK or r.end.y > screen.y + SLACK):
		say("tran doc man hinh", c, d[3], r.end.y if r.end.y > screen.y else -r.position.y, screen.y)
	var eye := _window(c, r)
	if eye[1] != "":
		say(eye[1], c, d[3], r.size.x, eye[0].size.x)
	var f := _frame(c) if not hand else null
	if f:
		var box: Rect2 = f.get_global_transform_with_canvas() * (Rect2(Vector2.ZERO, f.size) if not f is TextureButton else Rect2(30, 60, f.size.x - 60, f.size.y - 118))
		if box.intersects(r) and not box.grow(SLACK).encloses(r):
			say("tran khoi khung %s" % f.name.trim_prefix("@").get_slice("@", 0), c, d[3], maxf(box.position.x - r.position.x, maxf(r.end.x - box.end.x, maxf(box.position.y - r.position.y, r.end.y - box.end.y))) + box.size.x, box.size.x)
	if eye[0].has_area():
		all.append([eye[0], d[3], c])


## Chu sau nam tren mot tam nen rieng de len chu truoc thi la lop tren, khong phai hai chu lan vao nhau.
func _covered(a: Node, b: Node, x: Rect2) -> bool:
	for o: Array in [[a, b], [b, a]]:
		var n: Node = o[1]
		while n and n != root and not n.is_ancestor_of(o[0]) and n != o[0]:
			if n is Button and n != o[1] or n is PanelContainer or n is ColorRect:
				var box: Rect2 = (n as Control).get_global_transform_with_canvas() * Rect2(Vector2.ZERO, n.size)
				if box.encloses(x) and n.z_index > 0:
					return true
			n = n.get_parent()
	return false


# --- tien trinh
func state(kind: String) -> void:
	P.war = {"stars": {}, "up": {}, "weapon": "hammer", "best": 0, "seen": []}
	P.iron = 0
	var Camp: GDScript = load("res://game/flail/campaign.gd")
	var Meta: GDScript = load("res://game/flail/meta.gd")
	var Crew: GDScript = load("res://game/flail/crew.gd")
	if kind == "giua":
		for i in range(1, 18):
			P.war.stars[str(i)] = 3 if i < 11 else 2
		P.iron = 12640
		P.war.merge({"up": {"power": 2, "len": 1}, "weapon": "gear", "gems": 95, "xp": 520, "best": 9, "me": {"name": "Gió Mùa Đông"}, "bag": {"potion": 2}, "worn": ["boots", "flint"], "skins": ["fire"], "skin": "fire",
			"duel": {"cups": 840, "top": 860, "won": 21, "lost": 12, "run": 3, "paid": 2}, "stats": {"kills": 950, "blast": 60, "combo": 31, "boss": 3}, "skill_xp": {"an": 230}}, true)
	if kind == "du":
		P.war.hard = {}
		for i in range(1, 31):
			P.war.stars[str(i)] = 3
			P.war.hard[str(i)] = 3
		P.iron = 1234567
		for u: String in Camp.UPGRADES:
			P.war.up[u] = Camp.UPGRADES[u].prices.size()
		var xp := {}
		for id: String in Crew.HEROES:
			xp[id] = 900
		P.war.merge({"gems": 7654321, "xp": 99520, "best": 157, "hero": "linh", "heroes": Crew.HEROES.keys(), "outfits": Crew.OUTFITS.keys(), "arms": Camp.WEAPONS.keys(), "weapon": "anchor", "skill_xp": xp,
			"me": {"name": "WWWWWMMMMMWWWW", "frame": "legend"}, "bag": {"potion": 222, "keg": 111, "cards": 999, "core": 888}, "worn": ["boots", "flint", "badge"], "skins": Meta.SKINS.keys(), "skin": "gold",
			"duel": {"cups": 12840, "top": 12860, "won": 2100, "lost": 1200, "run": 33, "paid": 5}, "stats": {"kills": 1950000, "combo": 931, "boss": 1003, "blast": 6000, "fall": 55000, "bowl": 41000}}, true)
	Meta.w()


func open(id: String) -> void:
	m._drop(true)
	m.pages.feats = id == "feats"
	match id:
		"feats": m.show_screen("quests")
		"endless": m._open_endless()
		"card": m.profile.card()
		"name": m.profile.rename()
		"pics", "frames":
			m.profile._tab = id
			m.profile.look()
		"core": m._sell_core()
		"reward": m.pages.reward({"iron": 200, "gems": 10, "potion": 1, "core": 2})
		"short": m.vault.short(99999999)
		"leave": m._leave()
		"history": m.vault.history()
		"first": m.vault.first()
		_: m.show_screen(id)


## Bang dang mo thi chi do bang, khong thi do ca trang.
func page(tag: String) -> void:
	await wait(3)
	await look(tag, [m._pop] if m._pop else [m])


func _menu(tag: String) -> void:
	for id: String in PAGES + POPS:
		open(id)
		await page(id + tag)
	m._drop(true)
	for r in 6:
		for hard in [false, true]:
			m._region = r
			m._hard = hard
			m.show_screen("chapter")
			await page("vung_%d%s%s" % [r + 1, "_kho" if hard else "", tag])
			for i in range(r * 5 + 1, r * 5 + 6):
				m._hard = hard
				m._open_level(i)
				await page("man_%d%s%s" % [i, "_kho" if hard else "", tag])
			m._drop(true)
	m._hard = false
	for id: String in m.Meta.RELICS:
		m.pages._relic(id)
		await page("divat_%s%s" % [id, tag])
	for id: String in m.Campaign.WEAPONS:
		if m.Campaign.WEAPONS[id].has("gems"):
			m._sell_arm(id)
			await page("bua_%s%s" % [id, tag])
	for sku: String in load("res://game/flail/shop.gd").PACKS:
		m.vault.look(sku)
		await page("goi_%s%s" % [sku, tag])
	for what: Dictionary in [{"hero": "thiet"}, {"outfit": "aodai"}, {"arm": "anchor"}, {"skin": "gold"}, {"iron": 99999, "gems": 9999, "potion": 9, "keg": 9, "cards": 9, "core": 99}]:
		m.pages.reward(what)
		await page("qua_%s%s" % [what.keys()[0], tag])
	m._drop(true)


func _crew(tag: String) -> void:
	for h: String in m.vault.Crew.HEROES:
		for id: String in ["info", "skills", "wear"]:
			m.vault.page = id
			m.vault.look_hero = h
			m.vault.look_outfit = "-"
			m.show_screen("crew")
			await page("nguoi_%s_%s%s" % [h, id, tag])
	# moi loai bua dang cam: o xuong co ten, mo ta, cong tru
	for id: String in m.Campaign.WEAPONS:
		if m.Campaign.owned(id):
			P.war.weapon = id
			m.show_screen("workshop")
			await page("xuong_%s%s" % [id, tag])


func _story(tag: String) -> void:
	var Camp: GDScript = load("res://game/flail/campaign.gd")
	var all: Dictionary = Camp.story()
	for id: String in all:
		var s: CanvasLayer = load("res://game/battle/story_view.gd").new()
		root.add_child(s)
		s.start(all[id], 0, "bg_lobby")
		for i in all[id].size():
			s._shown = 1e6
			await wait(3)
			await look("truyen_%s_%d%s" % [id, i + 1, tag], [s])
			ok(s._text.get_line_count() <= 2, "[%s] thoai dai %d dong: %s" % [where, s._text.get_line_count(), s._text.text])
			s._shown = 1e6
			s.next()
	await wait(2)


## Mot tran that, roi lan luot dat tung loi nhac, chu lon, thanh trum va bang vao.
func _battle(tag: String) -> void:
	var Flail: GDScript = load("res://game/flail/flail.gd")
	var Camp: GDScript = load("res://game/flail/campaign.gd")
	var types := {}
	for n: int in [1, 3, 6, 8, 9, 13, 18, 30, 0]:
		var g := await _enter(n)
		if g == null:
			ok(false, "khong vao duoc man %d" % n)
			return
		types = g.view.sim.enemy_types
		var h: CanvasLayer = g.hud
		g.sim.kills = 9999
		g.sim.iron = 12345
		g.sim.combo = 124
		g.sim.combo_left = 1.2
		g.sim.fury = 2.0
		h.note_left = 0.0
		h._banner.modulate.a = 0.0
		h.update(0.0)
		await look("tran_%d%s" % [n, tag])
		if n == 1:
			h.guide = 1.0
			g.sim.combo = 0
			await look("chi_dan" + tag)
			h.guide = 0.0
			for i in 30:
				h.note = Camp.levels()[i].tip
				h.note_left = 3.0
				await look("nhac_man_%d%s" % [i + 1, tag])
			for id: String in Flail.FIRST:
				h.note = Flail.FIRST[id]
				await look("nhac_%s%s" % [id, tag])
			h.note_left = 0.0
			var big := []
			for id: String in Camp.MISSIONS:
				big.append(String(Camp.MISSIONS[id][0]).to_upper() + "\nCHẾ ĐỘ KHÓ")
			for id: String in Camp.BOSSES:
				big.append("TRÙM: " + String(types[id].name).to_upper())
			for d: Dictionary in Camp.REGIONS:
				big.append(String(d.name).to_upper())
			for t: Array in load("res://game/flail/modes.gd").TWISTS.values():
				big.append("THỬ THÁCH NGÀY\n" + String(t[0]).to_upper())
			for t: String in big:
				h.banner(t)
				h._banner_run.kill()
				h._banner.modulate.a = 1.0
				h._banner.scale = Vector2.ONE
				await look("chu_lon" + tag, [h._banner])
			h._banner.modulate.a = 0.0
			for hero: String in load("res://game/flail/crew.gd").HEROES:
				g.sim.kit.hero = hero
				await look("nut_no_%s%s" % [hero, tag])
			g.pause()
			await wait(2)
			await look("tam_dung" + tag, [h._modal])
			var ids: Array = g.sim.data.cards.keys()
			for i in range(0, ids.size(), 3):
				var some: Array[String] = []
				for k in 3:
					some.append(ids[(i + k) % ids.size()])
				h.show_cards(some, g.sim.data.cards)
				await wait(2)
				await look("the_%d%s" % [i / 3, tag], [h._modal])
		if n == 30:
			for id: String in Camp.BOSSES:
				var big: Object = g.sim.add(id)
				big.plates = 3
				await look("trum_%s%s" % [id, tag])
				g.sim.foes.erase(big)
		if n in [3, 8, 30, 0]:
			h.close_modal()
			g._ended = true
			g._paused = true
			g.sim.life = 0
			g._offer_rise()
			await wait(3)
			await look("danh_tiep_%d%s" % [n, tag], [h._modal])
			g._asking = false
			for won: bool in ([false] if n == 0 else [true]):
				g._paid = false
				g.sim.life = g.sim.life_max
				g.sim.phase = g.sim.Phase.WON if won else g.sim.Phase.LOST
				g._result(won)
				await wait(3)
				await look("ket_qua_%d%s" % [n, tag], [h._modal])
	for mode: String in ["daily", "hunt"]:
		var g := await _enter(0, mode)
		if g == null:
			ok(false, "khong vao duoc " + mode)
			return
		g._ended = true
		g.sim.phase = g.sim.Phase.LOST
		g._result(false)
		await wait(3)
		await look("ket_qua_%s%s" % [mode, tag], [g.hud._modal])
	Engine.time_scale = 1.0


func _enter(n: int, mode := "") -> Node:
	var Flail: GDScript = load("res://game/flail/flail.gd")
	Flail.current = n
	Flail.mode = mode
	Flail.hard = false
	Flail.take = []
	P.war.seen = load("res://game/flail/campaign.gd").story().keys()
	if change_scene_to_file("res://game/flail/flail.tscn") != OK:
		return null
	await wait(6)
	return current_scene


func _duel(tag: String) -> void:
	var Duel: GDScript = load("res://game/flail/duel.gd")
	Duel.auto = "0.5"
	Duel.fixed = 4
	change_scene_to_file("res://game/flail/duel.tscn")
	await wait(4)
	var g := current_scene
	await look("tim_tran" + tag, [g.hud._cover])
	var end := Time.get_ticks_msec() + 9000
	while g.hud.searching and Time.get_ticks_msec() < end:
		await process_frame
	await create_timer(0.8).timeout
	if g.hud._cover:
		await look("vs" + tag, [g.hud._cover])
	while not g.going and Time.get_ticks_msec() < end:
		await process_frame
	ok(g.going, "dau hang khong vao tran")
	g.pause()
	await wait(3)
	await look("dau_tam_dung" + tag, [g.hud._modal])
	g.hud.close_modal()
	g.duel.clock = 41.0
	g.hud.uncover()
	await create_timer(0.4).timeout
	await look("dau" + tag)
	for hero: String in load("res://game/flail/crew.gd").HEROES:
		g.duel.a.s.kit.hero = hero
		await look("dau_%s%s" % [hero, tag])
	for how: String in ["ko", "both", "time"]:
		for won: bool in [true, false]:
			g.duel.how = how
			g.duel.done = true
			g.duel.won = won
			g._left = false
			g._finish(won)
			await create_timer(0.35).timeout
			await look("dau_%s_%s%s" % [how, "thang" if won else "thua", tag], [g.hud._over])
			g._result()
			await create_timer(1.7).timeout
			await look("dau_kq_%s_%s%s" % [how, "thang" if won else "thua", tag], [g.hud._modal])
	g._left = true
	Duel.auto = ""
	Duel.fixed = -1
	Engine.time_scale = 1.0


func _ads(tag: String) -> void:
	var Ads: GDScript = load("res://game/core/ads.gd")
	for r: Array in Ads.REEL:
		var a: CanvasLayer = Ads.new()
		root.add_child(a)
		a._build(r)
		await create_timer(0.25).timeout
		await look("quang_cao_%s%s" % [r[1] if r[1] != "" else r[0], tag], [a])
		a._question()
		await wait(2)
		await look("quang_cao_hoi" + tag, [a._ask])
		a.queue_free()
		await wait(1)


## May do phai bat duoc loi co tinh dat ra, neu khong thi "0 hong" chang noi len gi.
func _proof() -> void:
	var box := Control.new()
	root.add_child(box)
	var put := func(kind: String) -> Control:
		var l: Label = K.label("Búa Xích Thần Sấm", 40, Color.WHITE, true)
		l.position = Vector2(100, 300)
		match kind:
			"cat":
				l.clip_text = true
				l.size = Vector2(120, 60)
			"tran man":
				l.position.x = 900
			"giua tu":
				l.text = "Khônggiankhổnglồ"
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.size = Vector2(150, 200)
			"giau dong":
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.max_lines_visible = 1
				l.size = Vector2(170, 60)
			"de nhau":
				var other: Label = K.label("Chữ khác", 40)
				other.position = Vector2(140, 310)
				box.add_child(other)
			"ve tay":
				var c := Control.new()
				c.draw.connect(func() -> void: line(c, K.bold(), Vector2(50, 200), "Búa Xích Thần Sấm", HORIZONTAL_ALIGNMENT_LEFT, 90.0, 40))
				return c
			"ngoai khung":
				var p := PanelContainer.new()
				p.position = Vector2(100, 300)
				p.size = Vector2(80, 80)
				var free := Control.new()
				p.add_child(free)
				l.position = Vector2(10, 10)
				free.add_child(l)
				return p
		return l
	for kind: String in ["lanh", "cat", "tran man", "giua tu", "giau dong", "de nhau", "ve tay", "ngoai khung"]:
		for c in box.get_children():
			c.free()
		box.add_child(put.call(kind))
		await wait(2)
		var before := [good, bad]
		silent = true
		await look("tu_kiem " + kind, [box])
		silent = false
		var caught: bool = bad > before[1]
		good = before[0]
		bad = before[1]
		ok(caught == (kind != "lanh"), "may do %s loi '%s'" % ["bao nham" if caught else "khong bat duoc", kind])
	told.clear()
	box.queue_free()
	await wait(1)


func run() -> void:
	P = root.get_node("Progress")
	K = load("res://game/core/ui_kit.gd")
	P.keep = false
	P.sound = false
	P.music = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="): part = a.get_slice("=", 1)
		if a.begins_with("--co="): only = a.get_slice("=", 1)
		if a.begins_with("--muc="): level = a.get_slice("=", 1)
		if a.begins_with("--rong="): wide = float(a.get_slice("=", 1))
		if a == "--soi": loud = true
	if wide != 1.0:
		for f: Font in [K.font(), K.bold(), K.title()]:
			if f is FontVariation:
				var was := f.get_string_size("Búa Xích", HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x
				f.variation_transform = Transform2D(Vector2(wide, 0), Vector2(0, 1), Vector2.ZERO)
				var now := f.get_string_size("Búa Xích", HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x
				if now < was * (1.0 + (wide - 1.0) * 0.6):      # may chu nay chi keo net, khong keo buoc: day gian chu cho du rong
					f.spacing_glyph = roundi(was * (wide - 1.0) / 8.0 * 0.7)
	_listen()
	root.size = Vector2i(540, 960)
	await _proof()
	for size: Vector2i in [Vector2i(540, 960), Vector2i(540, 1170)]:
		if only != "" and only != "%dx%d" % [size.x, size.y]:
			continue
		root.size = size
		K.notch = 90.0 if size.y > 1000 else 0.0
		for kind: String in ["moi", "giua", "du"]:
			if level != "" and level != kind:
				continue
			var tag := " %d %s" % [size.y, kind]
			state(kind)
			if part in ["", "menu", "crew"]:
				P.open_screen = "home"
				change_scene_to_file("res://game/menu/menu.tscn")
				await wait(4)
				m = current_scene
				if part in ["", "menu"]:
					await _menu(tag)
				if part in ["", "crew"]:
					await _crew(tag)
			if part in ["", "story"] and kind == "moi":
				await _story(tag)
			if part in ["", "battle"]:
				await _battle(tag)
				state(kind)
			if part in ["", "duel"] and kind != "moi":
				await _duel(tag)
				state(kind)
			if part in ["", "ads"] and kind != "giua":
				await _ads(tag)
	print("%d dat, %d hong" % [good, bad])
	quit(1 if bad else 0)
