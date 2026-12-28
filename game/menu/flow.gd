extends RefCounted
## Chuyen dong khi doi trang o sanh, mot cho cho moi man:
##   mo trang moi   nen hien, thanh tren truot xuong, tung khoi noi len lan luot
##   doi the        nen va thanh tren dung yen, o sang truot sang the moi, noi dung cu ra mot ben, noi dung moi vao ben kia
##   ban do - vung  phong vao dung cho vua bam, lui ra thi thu lai dung cho do
##   vung - vung    lat ngang ca tranh
## Dich bang offset_transform nen khong dung toi bo cuc, vung bam da dung cho ngay tu khung dau.

const Late := preload("res://game/core/late_picture.gd")
const TIME := 0.24                       ## giay cho mot lan doi
const STEP := 0.030                      ## moi khoi tre hon khoi truoc bay nhieu
const GROUP := {"offers": "shop", "treasury": "shop", "market": "shop", "workshop": "forge", "relics": "forge", "arena": "rank", "board": "rank"}
const ORDER := ["offers", "treasury", "market", "workshop", "relics", "arena", "board"]

var m: Control
var tabbed := false                      ## dang dung mot the khac cua cung mot trang: khong cho tung khoi noi len nua
var zoom := Vector2.ZERO                 ## cho vua bam tren ban do


func _init(menu: Control) -> void:
	m = menu


static func still() -> bool:
	return DisplayServer.get_name() == "headless"


static func kin(a: String, b: String) -> bool:
	return GROUP.get(a, a) == GROUP.get(b, b)


## Dich `c` tu `from` ve cho cua no.
static func ride(c: Control, from: Vector2, time := TIME, late := 0.0) -> Tween:
	c.offset_transform_enabled = true
	c.offset_transform_position = from
	var t := c.create_tween()
	if late > 0.0:
		t.tween_interval(late)
	t.tween_property(c, "offset_transform_position", Vector2.ZERO, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: c.offset_transform_enabled = false)
	return t


## Khoi thu `i` noi len va hien ro dan.
static func rise(c: Control, i: int, from := Vector2(0, 54)) -> void:
	var full := c.modulate.a
	var late := 0.03 + i * STEP
	c.modulate.a = 0.0
	ride(c, from, TIME + 0.04, late)
	var t := c.create_tween()
	t.tween_interval(late)
	t.tween_property(c, "modulate:a", full, 0.15)


## Nut tren ban do bat ra tai cho.
static func bud(c: Control, i: int) -> void:
	var full := c.modulate.a
	c.modulate.a = 0.0
	c.offset_transform_enabled = true
	c.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	c.offset_transform_scale = Vector2.ONE * 0.72
	var t := c.create_tween()
	t.tween_interval(0.05 + i * 0.035)
	t.tween_property(c, "modulate:a", full, 0.10)
	t.parallel().tween_property(c, "offset_transform_scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: c.offset_transform_enabled = false)


# --- doi trang
## `old` la trang vua roi, con nam trong cay; ham nay lo viec xoa no.
func turn(old: Control, was: String, now: Control) -> void:
	_freeze(old)
	if m.screen == "home":                   # sanh tu bay tung phan vao cho; trang cu mo dan o tren
		_over(old, now)
		_fade(old, 0.17)
		_go(old, "offset_transform_position", Vector2(0, 70), 0.17)
		return
	if was == "map" and m.screen == "chapter":
		_over(old, now)
		_lift(now, TIME + 0.02)
		_lean(old, zoom)
		_go(old, "offset_transform_scale", Vector2.ONE * 1.7, TIME + 0.06)
		_fade(old, TIME + 0.02)
		return
	if was == "chapter" and m.screen == "map":
		_over(old, now)
		_lift(now, TIME + 0.06)
		_fade(old, 0.15)
		_lean(now, zoom, false)
		for c: Control in _body(now):
			c.offset_transform_scale = Vector2.ONE * 1.45
			_go(c, "offset_transform_scale", Vector2.ONE, TIME + 0.06, true)
		return
	now.modulate.a = 0.0                     # nen moi hien tren trang cu, trang cu xoa sau
	now.create_tween().tween_property(now, "modulate:a", 1.0, 0.13)
	_bury(old, 0.15)
	if was == "home":
		for c: Control in _bar(now):
			ride(c, Vector2(0, -210), TIME)
	if m._list == null:
		_wake(now)


## Trang khong co danh sach (ban do, xep hang): cho tung phan trong trang vao cho.
func _wake(now: Control) -> void:
	var i := 0
	for c: Control in _body(now):
		if c is BaseButton and not c.has_meta("tab"):
			bud(c, i)
			i += 1
	for box: Node in now.find_children("*", "VBoxContainer", true, false):
		if box.get_parent() is MarginContainer and box.get_parent().get_parent() == now:
			for c: Node in box.get_children():
				if c is Control and not c.has_meta("own") and not (tabbed and c.get_index() == 0):
					rise(c, mini((c as Control).get_index(), 7))


## Doi the trong cung mot trang. `side`: 1 la the moi nam ben phai.
func swap(old: Control, now: Control, side: float) -> void:
	_freeze(old)
	_over(old, now)
	for c: Node in old.get_children():       # nen, thanh tren va hang the thi trang moi da co y het, chi noi dung cu mo dan
		if c is CanvasItem and (c.has_meta("bar") or c.has_meta("back") or c.has_meta("tab")):
			(c as CanvasItem).visible = false
	for b: Node in old.find_children("*", "Button", true, false):
		if b.has_meta("tab"):
			(b as Control).modulate.a = 0.0
	var gone := _inside(old)
	var come := _inside(now)
	if gone.is_empty() or come.is_empty():
		_fade(old, 0.16)
		_wake(now)
		return
	for c: Node in old.get_children():       # chi de lai noi dung cu
		if c is CanvasItem and not c.is_ancestor_of(gone[0]):
			(c as CanvasItem).visible = false
	var top := gone[-1].get_parent().get_child(0) as Control
	if top.get_children().any(func(c: Node) -> bool: return c.has_meta("slide")):
		for c: Node in top.get_children():
			if c is Control and not c.has_meta("slide"):
				(c as Control).modulate.a = 0.0
	else:
		top.modulate.a = 0.0
	for c: Control in gone:
		_go(c, "offset_transform_position", Vector2(-190.0 * side, 0), 0.15)
		_fade(c, 0.12)
	_bury(old, 0.17)
	for c: Control in come:
		if not c.has_meta("own"):
			var full := c.modulate.a
			c.modulate.a = 0.0
			c.create_tween().tween_property(c, "modulate:a", full, 0.16)
		ride(c, Vector2(230.0 * side, 0), TIME + 0.02)


## Phan duoi hang the: thu duoc truot khi doi the. Hang the luon la con dau tien cua cot.
func _inside(on: Control) -> Array[Control]:
	var out: Array[Control] = []
	for box: Node in on.get_children():
		if box is MarginContainer and box.get_child(0) is VBoxContainer:
			var column := box.get_child(0)
			for c: Node in column.get_child(0).get_children() if column.get_child_count() > 1 else []:
				if c.has_meta("slide"):          # buc vinh danh nam chung khoi voi hang the
					out.append(c)
			for c: Node in column.get_children():
				if c is Control and (c as Control).get_index() > 0:
					out.append(c)
	return out


## Lat sang vung ke ben: hai tranh di cung nhau, thanh tren dung yen.
func flip(old: Control, now: Control, side: float) -> void:
	_freeze(old)
	_over(old, now)
	var wide := m.get_viewport_rect().size.x
	for c: Control in _bar(old):
		c.visible = false
	for c: Control in _body(old):
		_go(c, "offset_transform_position", Vector2(-wide * side, 0), 0.32, true)
	for c: Control in _body(now):
		ride(c, Vector2(wide * side, 0), 0.32)
	_lift(now, 0.33)
	_bury(old, 0.33)


# --- o sang cua hang the
## Ghi lai cho cua tung the truoc khi xoa trang cu: { ten ca hang: { "on": ten the sang, ten the: o } }
static func marks(on: Node) -> Dictionary:
	var out := {}
	if on == null or still():
		return out
	for b: Node in on.find_children("*", "Button", true, false):
		if b.has_meta("tab"):
			var key := _row(b)
			if not out.has(key):
				out[key] = {}
			out[key][(b as Button).text] = (b as Control).get_global_rect()
			if b.get_meta("tab"):
				out[key]["on"] = (b as Button).text
	return out


## O sang truot tu the cu sang the moi. Ba lop: nen the, o sang, chu; nen chu cua the nao cung doc duoc suot luc truot.
static func glide(on: Node, was: Dictionary) -> void:
	if was.is_empty() or not is_instance_valid(on):
		return
	for n: Node in on.find_children("*", "Button", true, false):
		if not n.has_meta("tab") or not n.get_meta("tab"):
			continue
		var b := n as Button
		var row: Dictionary = was.get(_row(b), {})
		if not row.has("on") or row.on == b.text or not row.has(b.text):
			continue
		var from: Rect2 = row[row.on]
		var to: Rect2 = row[b.text]
		var all := b.get_parent().get_children().filter(func(c: Node) -> bool: return c.has_meta("tab"))
		var dull: StyleBox = null
		for c: Button in all:
			if c != b:
				dull = c.get_theme_stylebox("normal")
		var back: Array[Callable] = []
		for c: Button in all:
			var own := c.get_theme_stylebox("normal")
			var held := c.get_theme_stylebox("pressed")
			var bare := StyleBoxEmpty.new()
			for side: int in 4:
				bare.set_content_margin(side, own.get_margin(side))
			for state: String in ["normal", "hover", "pressed"]:
				c.add_theme_stylebox_override(state, bare)
			var seat := _pane(c, dull, 0)
			seat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			c.z_index = 2
			back.append(func() -> void:
				for state: String in ["normal", "hover", "pressed"]:
					c.add_theme_stylebox_override(state, held if state == "pressed" else own)
				c.z_index = 0
				seat.queue_free())
			if c == b:
				var pill := _pane(b, own, 1)
				pill.position = from.position - to.position
				pill.size = from.size
				var t := pill.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				t.tween_property(pill, "position", Vector2.ZERO, TIME)
				t.tween_property(pill, "size", to.size, TIME)
				t.chain().tween_callback(func() -> void:
					for f in back:
						f.call()
					pill.queue_free())


static func _pane(on: Control, look: StyleBox, z: int) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", look)
	p.show_behind_parent = true
	p.z_as_relative = false
	p.z_index = z
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(p)
	return p


static func _row(b: Node) -> String:
	var all := PackedStringArray()
	for c: Node in b.get_parent().get_children():
		if c.has_meta("tab"):
			all.append((c as Button).text)
	return "|".join(all)


# --- viec vat
func _freeze(old: Control) -> void:
	old.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	for n in old.find_children("*", "SubViewport", true, false):
		(n as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED


## Trang cu nam tren trang moi, duoi bang noi va do dang bay.
func _over(old: Control, now: Control) -> void:
	m.move_child(old, now.get_index())


func _bar(on: Control) -> Array:
	return on.get_children().filter(func(c: Node) -> bool: return c.has_meta("bar"))


## Thanh tren nam tren tranh dang phong hay dang truot, xong thi ve cho cu.
func _lift(on: Control, time: float) -> void:
	for c: Control in _bar(on):
		c.z_index = 1
		var t := c.create_tween()
		t.tween_interval(time)
		t.tween_property(c, "z_index", 0, 0.0)


func _body(on: Control) -> Array:
	return on.get_children().filter(func(c: Node) -> bool: return c is Control and not c.has_meta("bar"))


## Phong quanh diem `at` cua man hinh. `whole`: ca trang, khong thi tung phan than trang.
func _lean(on: Control, at: Vector2, whole := true) -> void:
	for c: Control in _bar(on):
		if whole:
			c.visible = false
	for c: Control in ([on] if whole else _body(on)):
		c.offset_transform_enabled = true
		c.offset_transform_pivot_ratio = Vector2.ZERO
		c.offset_transform_pivot = at - c.global_position


func _go(c: Control, what: String, to: Vector2, time: float, soft := false) -> void:
	c.offset_transform_enabled = true
	var t := c.create_tween()
	t.tween_property(c, what, to, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if soft else Tween.EASE_IN)
	if to == Vector2.ZERO or to == Vector2.ONE:
		t.tween_callback(func() -> void: c.offset_transform_enabled = false)


func _fade(c: Control, time: float) -> void:
	c.create_tween().tween_property(c, "modulate:a", 0.0, time)
	if c.get_parent() == m:
		_bury(c, time + 0.02)


func _bury(old: Control, late: float) -> void:
	var t := old.create_tween()
	t.tween_interval(late)
	t.tween_callback(m._bury.bind(old))
