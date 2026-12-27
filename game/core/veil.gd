extends CanvasLayer
## Man chuyen canh: hai canh cong sat dong sap, khoa bua chot lai, tai canh moi roi mo ra. Nam o goc cay nen khong mat khi canh cu bi xoa.
## Goi: Veil.go("res://...tscn"), hoac Veil.go(path, "MÀN 7", "Cầu Vực") de hien ten tran. Khong dat class_name.
## Chay bang dong ho that nen khong ket khi thoi gian dang cham, game dang tam dung hay app vua bi an.

const Juice := preload("res://game/core/juice.gd")
const SHUT := 0.26                       ## giay khep
const OPEN := 0.34                       ## giay mo
const HOLD := 0.10                       ## dong toi thieu
const READ := 0.42                       ## dong toi thieu khi co chu, cho kip doc
const LATE := 2.5                        ## canh moi mai chua on dinh thi cung mo
const BACK := Color(0.075, 0.066, 0.078)

enum {IDLE, SHUTTING, CLOSED, OPENING}

static var _on: CanvasLayer

var _state := IDLE
var _age := 0.0                          ## da o trong buoc nay bao lau
var _path := ""
var _then: Array = []                    ## canh moi doi di tiep ngay luc cua dang mo
var _calm := 0
var _seen := 0
var _tick := 0
var _knock := 0.0
var _root: Control
var _doors: Array[Control] = []
var _seam: ColorRect
var _lock: Control
var _sign: PanelContainer
var _title: Label
var _sub: Label


## Doi canh. `title`, `sub` de trong thi khong treo bang ten.
static func go(path: String, title := "", sub := "") -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if DisplayServer.get_name() == "headless":
		tree.change_scene_to_file(path)
		return
	if not is_instance_valid(_on):
		_on = (load("res://game/core/veil.gd") as GDScript).new()
		tree.root.add_child(_on)
	if title == "" and path.ends_with("/flail.tscn"):
		var named := _battle()
		title = named[0]
		sub = named[1]
	_on._ask(path, title, sub)


## Ten tran sap vao, cho bang ten tren cua.
static func _battle() -> Array:
	var f: GDScript = load("res://game/flail/flail.gd")
	var c: GDScript = load("res://game/flail/campaign.gd")
	var n: int = f.get("current")
	if String(f.get("mode")) != "":
		return ["SĂN TRÙM", "Sáu trùm liên tiếp"] if f.get("mode") == "hunt" else ["THỬ THÁCH NGÀY", ""]
	if n <= 0:
		return ["VÔ TẬN", ""]
	return ["MÀN %d%s" % [n, " KHÓ" if f.get("hard") else ""], c.REGIONS[c.region(n)].name]


## Cua dang che man hinh (canh choi co the doi mo xong roi moi bat dau).
static func busy() -> bool:
	return is_instance_valid(_on) and _on._state != IDLE and (_on._state != OPENING or _on._age < OPEN * 0.6)


func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE   # chan cham nam o _input
	add_child(_root)
	for side in 2:
		var d := Control.new()
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.draw.connect(_paint.bind(d, side == 1))
		_root.add_child(d)
		_doors.append(d)
	_seam = ColorRect.new()
	_seam.color = Color(1.0, 0.72, 0.35)
	_seam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_seam)
	_sign = UiKit.panel("sign", 1.15)
	_sign.custom_minimum_size = Vector2(780, 470)
	_root.add_child(_sign)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	var low := MarginContainer.new()         # long bang nam thap hon vom
	low.add_theme_constant_override("margin_top", 44)
	low.add_child(col)
	_sign.add_child(low)
	_title = UiKit.center(UiKit.label("", 88, UiKit.AMBER, true))
	_sub = UiKit.center(UiKit.label("", 50))
	for t: Label in [_title, _sub]:
		t.autowrap_mode = TextServer.AUTOWRAP_OFF
		col.add_child(t)
	_lock = Control.new()
	_lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lock.size = Vector2(330, 330)
	_lock.pivot_offset = _lock.size * 0.5
	_root.add_child(_lock)
	for o: Array in [["kit/node_next", 330.0, Color(0.62, 0.55, 0.52)], ["arena/fury_an", 236.0, Color.WHITE]]:
		var p := TextureRect.new()
		p.texture = UiKit.tex(o[0])
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.size = Vector2.ONE * float(o[1])
		p.position = (_lock.size - p.size) * 0.5
		p.self_modulate = o[2]
		_lock.add_child(p)
	_root.resized.connect(_fit)
	_fit()


func _fit() -> void:
	for d in _doors:
		d.size = Vector2(_root.size.x * 0.5 + 1.0, _root.size.y)
		d.queue_redraw()
	_place(1.0)


## Mot canh: khung sat dinh tan vang, hai o lom va dai ngang giua cho khoa. Chi ve mot lan, sau do chi doi cho.
func _paint(d: Control, right: bool) -> void:
	var s := d.size
	d.draw_rect(Rect2(Vector2.ZERO, s), BACK)
	if right:                                # canh phai soi guong canh trai
		d.draw_set_transform(Vector2(s.x, 0), 0.0, Vector2(-1.0, 1.0))
	var rid := d.get_canvas_item()
	UiKit.kit("window", 1.1).draw(rid, Rect2(-60, -46, s.x + 62, s.y + 92))
	var mid := s.y * 0.5
	var tall := mid - 330.0
	for y: float in [110.0, mid + 220.0]:
		UiKit.kit("window", 0.62, Color(0.72, 0.70, 0.76)).draw(rid, Rect2(70, y, s.x - 190, tall))
		for k in 3:                          # nep noi doc trong o
			var x := 70.0 + (s.x - 190.0) * (k + 1) / 4.0
			d.draw_rect(Rect2(x - 3, y + 62, 6, tall - 124), Color(0, 0, 0, 0.35))
			d.draw_rect(Rect2(x + 3, y + 62, 2, tall - 124), Color(1, 1, 1, 0.05))
	for y: float in [mid - 150.0, mid + 118.0]:      # hai dai om lay khoa
		d.draw_rect(Rect2(0, y, s.x, 32), Color(0.27, 0.245, 0.26))
		d.draw_rect(Rect2(0, y, s.x, 5), Color(0.42, 0.38, 0.39))
		d.draw_rect(Rect2(0, y + 27, s.x, 5), Color(0.10, 0.09, 0.10))
		for k in 6:
			var c := Vector2(60.0 + k * (s.x - 120.0) / 5.0, y + 16.0)
			d.draw_circle(c + Vector2(0, 2), 10.0, Color(0.10, 0.07, 0.05))
			d.draw_circle(c, 9.0, Color(0.80, 0.52, 0.16))
			d.draw_circle(c - Vector2(2, 3), 4.0, Color(1.0, 0.82, 0.42))
	d.draw_rect(Rect2(s.x - 8, 0, 8, s.y), Color(0.03, 0.025, 0.03))
	d.draw_set_transform(Vector2.ZERO)


func _ask(path: String, title: String, sub: String) -> void:
	if _state == OPENING:                    # canh moi goi di tiep luc cua dang mo: khep lai tu cho dang dung
		var left := 1.0 - _gap()
		_start(path, title, sub)
		_age = SHUT * sqrt(clampf(left, 0.0, 1.0))
	elif _state == CLOSED and _seen > 0:     # canh moi vua hien ra da goi di canh khac: doi them mot lan trong luc cua con dong
		_then = [path]
		_write(_title, title, 88)            # bang ten phai la cua canh sap toi
		_write(_sub, sub, 50)
		_sub.visible = sub != ""
	elif _state == IDLE:                     # dang khep ma bam lan nua thi bo qua
		_start(path, title, sub)


func _start(path: String, title: String, sub: String) -> void:
	_path = path
	_then = []
	_state = SHUTTING
	_age = 0.0
	_seen = 0
	_tick = Time.get_ticks_msec()
	_write(_title, title, 88)
	_write(_sub, sub, 50)
	_sub.visible = sub != ""
	visible = true
	_place(_gap())
	Sfx.play("gate_shut", 1.0, -4.0)


## Chu dai thi tu co lai cho vua long bang.
func _write(t: Label, text: String, most: int) -> void:
	t.text = text
	var long := t.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, most).x
	t.add_theme_font_size_override("font_size", mini(most, int(most * 530.0 / maxf(long, 1.0))))


func _step(state: int) -> void:
	_state = state
	_age = 0.0


## Hai canh cach nhau bao xa: 0 = khit, 1 = ra het man hinh.
func _gap() -> float:
	match _state:
		SHUTTING:
			var k := clampf(_age / SHUT, 0.0, 1.0)
			return 1.0 - k * k               # roi nhanh dan roi sap
		CLOSED:
			return 0.0
		OPENING:
			var k := clampf(_age / OPEN - 0.12, 0.0, 0.88) / 0.88
			return k * k * (3.0 - 2.0 * k)
	return 1.0


func _place(gap: float) -> void:
	var s := _root.size
	var half := s.x * 0.5
	var shake := Vector2(sin(_knock * 90.0), cos(_knock * 70.0)) * 16.0 * _knock / 0.2 if _knock > 0.0 else Vector2.ZERO
	_doors[0].position = Vector2(-gap * (half + 20.0), 0) + shake * Vector2(0.3, 1.0)
	_doors[1].position = Vector2(half - 1.0 + gap * (half + 20.0), 0) + shake * Vector2(-0.3, 1.0)
	var middle := Vector2(half, s.y * 0.5)
	_seam.size = Vector2(6.0 + 26.0 * _knock / 0.2, s.y)
	_seam.position = Vector2(half - _seam.size.x * 0.5, 0)
	_seam.color.a = 0.75 * _knock / 0.2
	_lock.position = middle - _lock.size * 0.5 + shake
	_sign.visible = _title.text != "" and _state in [CLOSED, OPENING]
	_sign.position = Vector2(half - _sign.size.x * 0.5, s.y * 0.5 + 172.0) + shake * 0.5
	match _state:
		SHUTTING:                            # khoa nen xuong dung luc hai canh cham nhau
			var k := clampf((_age / SHUT - 0.45) / 0.55, 0.0, 1.0)
			_lock.modulate.a = k
			_lock.scale = Vector2.ONE * lerpf(2.1, 1.0, k * k)
			_lock.rotation = lerpf(-0.9, 0.0, k)
		CLOSED:
			_lock.modulate.a = 1.0
			_lock.scale = Vector2.ONE * (1.0 + 0.06 * _knock / 0.2)
			_lock.rotation = 0.0
			_sign.modulate.a = clampf(_age / 0.10, 0.0, 1.0)
		_:
			var k := clampf(_age / (OPEN * 0.42), 0.0, 1.0)
			_lock.modulate.a = 1.0 - k
			_lock.scale = Vector2.ONE * (1.0 + 0.25 * k)
			_lock.rotation = 1.2 * k
			_sign.modulate.a = 1.0 - k


func _process(_delta: float) -> void:
	if _state == IDLE:
		return
	var now := Time.get_ticks_msec()
	var spent := (now - _tick) / 1000.0
	_tick = now
	_age += minf(spent, 0.034)               # khung dai (dang tai, app bi an) khong lam nhay mat doan dong mo
	_knock = maxf(0.0, _knock - minf(spent, 0.034))
	match _state:
		SHUTTING:
			if _age >= SHUT + 0.02:
				_land()
		CLOSED:
			_watch(spent)
		OPENING:
			if _age >= OPEN:
				_state = IDLE
				visible = false
				return
	_place(_gap())


## Hai canh vua khit: rung, toe lua, doi canh.
func _land() -> void:
	_step(CLOSED)
	_seen = 0
	_calm = 0
	_knock = 0.2
	_sign.reset_size()
	Juice.burst(_root, _root.size * 0.5, "spark")
	if Progress.shake:
		Input.vibrate_handheld(35)
	_swap.call_deferred(_path)


func _swap(path: String) -> void:
	await get_tree().process_frame           # ve xong khung cua dong khit roi moi tai, khong thi may dung hinh luc con ho
	await get_tree().process_frame
	Engine.time_scale = 1.0                  # canh cu co the dang lam cham hoac tam dung
	get_tree().paused = false
	var bad := ERR_FILE_NOT_FOUND
	if ResourceLoader.exists(path):
		bad = get_tree().change_scene_to_file(path)
	if bad != OK:
		push_error("Veil: khong mo duoc %s (%s)" % [path, error_string(bad)])
	_seen = 1
	_age = 0.0


## Cua dang dong: doi canh moi chay duoc vai khung deu roi moi mo.
func _watch(spent: float) -> void:
	if _seen == 0:
		return
	_seen += 1
	if not _then.is_empty():
		_path = _then[0]
		_then = []
		_seen = 0
		_calm = 0
		_swap.call_deferred(_path)
		return
	_calm = _calm + 1 if spent < 0.045 and get_tree().current_scene != null else 0
	if (_calm >= 3 and _seen > 5 and _age >= (READ if _title.text != "" else HOLD)) or _age >= LATE:
		_step(OPENING)
		Sfx.play("gate_open", 1.0, 0.0)


## Cua con che thi khong cho cham xuyen qua.
func _input(event: InputEvent) -> void:
	if busy() and (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventKey):
		get_viewport().set_input_as_handled()
