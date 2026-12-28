class_name UiKit
## Mau, chu va nut dung chung cho moi man hinh.

const Late := preload("res://game/core/late_picture.gd")

const INK := Color(0.105, 0.09, 0.10)
const IRON := Color(0.19, 0.17, 0.185)
const IRON_LIGHT := Color(0.29, 0.26, 0.275)
const BONE := Color(0.95, 0.91, 0.85)
const MUTED := Color(0.70, 0.66, 0.64)
const AMBER := Color(1.0, 0.70, 0.28)
const TEAL := Color(0.25, 0.85, 0.88)
const RED := Color(1.0, 0.36, 0.26)
const BRONZE := Color(0.55, 0.42, 0.25)
## Thang co chu: moi nhan tu tron ve nac gan nhat, nen ca game chi con chung nay co.
const STEPS := [24, 28, 32, 36, 42, 50, 60, 76]

## Moi khung: moc cat ngang, moc cat doc, co mac dinh, le noi dung [trai, tren, phai, duoi], long trong.
const KIT := {
	"btn": [[0, 130, 180, 277, 327, 457], [0, 205, 265, 401], 1.0, [70, 100, 70, 44], Rect2(60, 92, 337, 268)],
	"tab": [[0, 62, 268, 328], [0, 60, 78, 139], 0.72, [44, 22, 44, 22], Rect2(26, 22, 276, 94)],
	"window": [[0, 100, 742, 842], [0, 100, 884, 984], 0.85, [84, 84, 84, 84], Rect2(60, 60, 722, 864)],
	"speech": [[0, 380, 780, 886], [0, 130, 200, 322], 1.12, [100, 124, 100, 60], Rect2(80, 8, 282, 74)],
	"hint": [[0, 70, 418, 488], [0, 70, 157, 227], 0.72, [52, 46, 52, 46], Rect2(36, 30, 416, 168)],
	"slot": [[0, 60, 168, 228], [0, 60, 168, 229], 0.6, [22, 22, 22, 22], Rect2(34, 34, 160, 160)],
	"pill": [[0, 85, 172, 247, 334, 419], [0, 50, 56, 108], 0.7, [66, 12, 66, 12], Rect2(66, 22, 286, 62)],
	"row": [[0, 200, 1330, 1424], [0, 206], 0.92, [54, 12, 40, 12], Rect2(56, 48, 122, 116)],
	"topbar": [[0, 125, 270, 340, 475, 548, 700, 752, 895, 1026], [112, 177], 0.55, [0, 0, 0, 0], Rect2()],
	"console": [[210, 375, 520, 925, 1080, 1239], [0, 170, 360], 0.74, [0, 0, 0, 0], Rect2()],
	"bar_gate": [[0, 250, 500, 925, 1270, 1379], [0, 182], 0.62, [0, 0, 0, 0], Rect2(212, 70, 1110, 72)],
	"bar_boss": [[0, 350, 410, 985, 1060, 1405], [0, 196], 0.62, [0, 0, 0, 0], Rect2(212, 64, 1120, 80)],
	"bar_balance": [[0, 190, 580, 815, 1210, 1396], [0, 139], 0.62, [0, 0, 0, 0], Rect2(100, 38, 1196, 62)],
	"bar_chain": [[0, 215, 1175, 1388], [0, 79], 0.62, [0, 0, 0, 0], Rect2(200, 16, 990, 46)],
	"fill": [[0, 26, 330, 356], [0, 47], 1.0, [0, 0, 0, 0], Rect2()],
	"plate_win": [[0, 190, 740, 930], [0, 171], 0.86, [130, 30, 130, 30], Rect2()],
	"plate_lose": [[0, 200, 740, 944], [0, 209], 0.86, [130, 30, 130, 44], Rect2()],
	"sign": [[0, 140, 180, 485, 525, 669], [0, 250, 300, 363], 1.0, [90, 150, 90, 50], Rect2(90, 170, 490, 150)],
}

static var notch := -1.0                 ## bai kiem tra dat so nay de gia lam may co tai tho
static var _kit := {}
static var _plain: Font                  ## phong co san cua may choi, lam nen khi chua co phong rieng va do cho ky tu phong rieng thieu
static var _font: Font
static var _bold: Font
static var _title: Font
static var _tex := {}                    ## giu tham chieu, neu khong tranh bi giai phong truoc khi ve
static var _warming := false


# --- phong chu: ca game lay o day
const FACE := "res://assets/fonts/chu.ttf"


static func _static_init() -> void:
	dress()


## Chu thuong.
static func font() -> Font:
	return _font


## Chu dam: ten, so, nut.
static func bold() -> Font:
	return _bold


## Tieu de va so lon.
static func title() -> Font:
	return _title


## Thay phong cho ca game. Bo trong thi lay FACE, chua co tep thi giu phong co san. Bai kiem tra dua phong rong hon vao day.
static func dress(own: Font = null) -> void:
	if _plain == null:
		_plain = ThemeDB.fallback_font
	if own == null:
		own = load(FACE) if ResourceLoader.exists(FACE) else _plain
	_font = _cut(own, 500, 0.0, 6)
	_bold = _cut(own, 700, 0.9, 7)
	_title = _cut(own, 800, 0.9, 16)
	ThemeDB.fallback_font = _font                # nhan khong dat phong rieng cung an theo
	ThemeDB.get_default_theme().default_font = _font


## Mot do dam: phong bien thien thi keo truc wght, phong thuong thi to vien cho day len.
## `trim`: phong rieng cao dong gap ruoi phong co san, bot chung nay diem anh chia deu tren duoi; dau thanh van ve du vi nhan khong cat theo dong.
static func _cut(own: Font, weight: int, thick: float, trim: int) -> Font:
	var tag := TextServerManager.get_primary_interface().name_to_tag("wght")
	var many := own.get_supported_variation_list().has(tag)
	if not many and thick == 0.0:
		return own
	var f := FontVariation.new()
	f.base_font = own
	if many:
		f.variation_opentype = {tag: weight}
	else:
		f.variation_embolden = thick
	if own != _plain:
		f.fallbacks = [_plain]
		f.spacing_top = -(trim / 2)
		f.spacing_bottom = -(trim - trim / 2)
	return f


## Nhan mot dong trong o hep: chu dai qua `room` thi nho lai cho vua.
static func snug(l: Label, room: float) -> Label:
	l.add_theme_font_size_override("font_size", fit(l.text, l.get_theme_font_size("font_size"), room, l.get_theme_font("font")))
	return l


## Co chu lon nhat khong qua `size` ma `text` van nam gon mot dong trong be ngang `room`.
static func fit(text: String, size: int, room: float, f: Font = null) -> int:
	var wide := (f if f else bold()).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return size if wide <= room or wide <= 0.0 else maxi(20, floori(size * room / wide))


static func box(color: Color, radius := 22, border := 0, border_color := Color.BLACK) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = border_color
	s.content_margin_left = 34
	s.content_margin_right = 34
	s.content_margin_top = 24
	s.content_margin_bottom = 24
	return s


static func tex(id: String) -> Texture2D:
	if id.begins_with("bg_"):                # tranh nen moi tam vai MB: roi trang thi tra bo nho
		return load("res://assets/ui/%s.jpg" % id)
	if not _tex.has(id):
		_tex[id] = load("res://assets/ui/%s.png" % id)
	return _tex[id]


## Nap san bieu tuong o luong phu luc nguoi choi dang dung o sanh, de lan dau mo trang khong khung.
static func warm(list: Array) -> void:
	if DisplayServer.get_name() == "headless" or _warming:
		return
	_warming = true
	var tree := Engine.get_main_loop() as SceneTree
	for id: String in list:
		if not _warming:
			break
		var path := "res://assets/ui/%s.png" % id
		if _tex.has(id) or ResourceLoader.load_threaded_request(path) != OK:
			continue
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		var t := ResourceLoader.load_threaded_get(path) as Texture2D
		if t and not _tex.has(id) and _warming:
			_tex[id] = t
		await tree.process_frame
	_warming = false


## Roi sanh vao tran: tra bo nho cua hinh chi menu dung. Tran can hinh nao thi tu nap lai sau cua che.
static func forget() -> void:
	_warming = false
	Late.forget()
	for id: String in _tex.keys():
		if id.begins_with("hero/") or id.begins_with("relic/") or id.begins_with("shop/") or id.begins_with("skill/") or id.begins_with("up/") or id.begins_with("arena/") or id.begins_with("kit/arm_") or id.begins_with("kit/foe_"):
			_tex.erase(id)


## Khung ve tay keo gian theo chin o; `edge` la be day goc trong tranh, `pad` la le noi dung.
static func art(id: String, edge: int, pad := 34, tint := Color.WHITE) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex(id)
	s.set_texture_margin_all(edge)
	s.set_content_margin_all(pad)
	s.modulate_color = tint
	return s


static func sheet(id: String) -> Texture2D:
	if id == "sym_next" and not _tex.has("kit/sym_next"):      # mui ten sang phai la mui ten lui lat nguoc
		var i := tex("kit/sym_back").get_image()
		if i.is_compressed():
			i.decompress()
		i.flip_x()
		i.generate_mipmaps()
		_tex["kit/sym_next"] = ImageTexture.create_from_image(i)
	return tex("kit/" + id)


## Co chu gan nhat trong thang; bang nhau thi lay co lon.
static func step(size: int) -> int:
	if size <= STEPS[0] or size >= STEPS[-1]:
		return size
	var best: int = STEPS[0]
	for n: int in STEPS:
		if absi(n - size) <= absi(best - size):
			best = n
	return best


## So co dau cham hang nghin: 1.234.567.
static func num(n: int) -> String:
	var t := str(absi(n))
	var out := ""
	while t.length() > 3:
		out = "." + t.right(3) + out
		t = t.left(-3)
	return ("-" if n < 0 else "") + t + out


## So tien tren thanh: tu mot trieu thi viet gon "1,23 Tr".
static func coin(n: int) -> String:
	if n < 1000000:
		return num(n)
	var m := n / 1000000.0
	return (String.num(floorf(m * 100.0) / 100.0, 2) if m < 100.0 else num(int(m))).replace(".", ",") + " Tr" if m < 1000.0 else num(int(m)) + " Tr"


## Nut lun xuong khi bam, nay len khi tha. Nhin trang thai ve cua nut nen luc bam bi huy (chuyen sang cuon) no cung tu nay len.
static func springy(b: BaseButton, deep := 0.95) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var now := {"down": false, "run": null}
	b.draw.connect(func() -> void:
		var down := b.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]
		if down == now.down:
			return
		now.down = down
		if now.run:
			(now.run as Tween).kill()
		b.pivot_offset = b.size * 0.5
		var t := b.create_tween()
		now.run = t
		if down:
			t.tween_property(b, "scale", Vector2.ONE * deep, 0.05)
		else:
			t.tween_property(b, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


## The chuyen trang: khung phang, the dang mo sang len va co gach vang. Khong giong nut hanh dong (vang) de moi man chi co mot nut noi.
static func tab(text: String, action: Callable, on: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 100)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", bold())
	b.add_theme_font_size_override("font_size", 36)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, AMBER if on else BONE)
	for state: String in ["normal", "hover", "pressed"]:
		var s := box(Color(IRON_LIGHT, 0.98) if on else Color(INK, 0.90 if state != "pressed" else 1.0), 22, 3, Color(AMBER, 0.9) if on else Color(MUTED, 0.35))
		s.border_width_bottom = 9 if on else 3
		s.content_margin_left = 12
		s.content_margin_right = 12
		b.add_theme_stylebox_override(state, s)
	springy(b)
	b.set_meta("tab", on)
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		if not on:                       # bam vao the dang mo thi khong dung lai trang
			action.call())
	return b


## Dau tich ngoc: viec da xong, qua da nhan.
static func tick(size := 64.0, tone := TEAL) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2.ONE * size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var o := c.size * 0.5
		var p := PackedVector2Array([o + Vector2(-0.32, 0.02) * size, o + Vector2(-0.08, 0.26) * size, o + Vector2(0.34, -0.24) * size])
		c.draw_polyline(p, INK, size * 0.30, true)
		c.draw_polyline(p, tone, size * 0.16, true))
	return c


## Vien chu toi de doc duoc tren nen tranh.
static func outline(l: Label, wide := 14) -> Label:
	l.add_theme_constant_override("outline_size", wide)
	l.add_theme_color_override("font_outline_color", INK)
	return l


## Hinh nho theo ten: "relic/gem" va "icon_iron" nam ngoai thu muc kit, con lai la hinh cua kit.
static func pic(id: String) -> Texture2D:
	return tex(id) if "/" in id or id.begins_with("icon_") or id.begins_with("face_") else sheet(id)


## Khung tu UI kit. `id` la ten file; cach cat lay theo ten nhom (btn_teal -> btn).
static func kit(id: String, scale := 0.0, tint := Color.WHITE, pad := -1.0) -> KitBox:
	var key := "%s|%s|%s|%s" % [id, scale, tint, pad]
	if _kit.has(key):
		return _kit[key]
	var d: Array = KIT[id] if KIT.has(id) else KIT[id.get_slice("_", 0)]
	var b := KitBox.new()
	b.texture = sheet(id)
	b.xs = d[0]
	b.ys = d[1]
	b.scale = scale if scale > 0.0 else d[2]
	b.inner = d[4]
	b.tint = tint
	b.content_margin_left = d[3][0]
	b.content_margin_top = d[3][1]
	b.content_margin_right = d[3][2]
	b.content_margin_bottom = d[3][3]
	if pad >= 0.0:
		b.set_content_margin_all(pad)
	_kit[key] = b
	return b


static func panel(id: String, scale := 0.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", kit(id, scale))
	return p


## O vuong vien xanh chua mot hinh.
static func slot(id: String, size: float, dim := false) -> PanelContainer:
	var p := panel("slot", size / 228.0)
	p.custom_minimum_size = Vector2(size, size)
	var face := icon("icon_iron", size - 48.0)
	face.texture = pic(id)
	face.modulate = Color(0.45, 0.45, 0.5) if dim else Color.WHITE
	p.add_child(face)
	return p


static func _states(b: Button, id: String, scale := 0.0, pad := -1.0) -> void:
	b.add_theme_stylebox_override("normal", kit(id, scale, Color.WHITE, pad))
	b.add_theme_stylebox_override("hover", kit(id, scale, Color(1.08, 1.08, 1.08), pad))
	b.add_theme_stylebox_override("pressed", kit(id, scale, Color(0.7, 0.7, 0.7), pad))
	b.add_theme_stylebox_override("disabled", kit(id, scale, Color(0.62, 0.62, 0.62), pad))
	springy(b)


static func _ink(b: Button, ink: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_color_override("icon_%s_color" % state, ink)
	b.add_theme_color_override("icon_disabled_color", Color(MUTED, 0.95))


## Nut vuong chi co ky hieu trang.
static func round_button(sym: String, action: Callable, size := 116.0, ink := BONE) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(size, size)
	b.size = Vector2(size, size)
	b.icon = sheet("sym_" + sym)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ink(b, ink)
	_states(b, "slot", size / 228.0, size * 0.27)
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		action.call())
	return b


## Nut khung co hinh mau o tren, chu nho o duoi.
static func image_button(face: String, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	b.icon = pic(face)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_font_override("font", bold())
	b.add_theme_font_size_override("font_size", 32)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, BONE)
	b.add_theme_color_override("font_disabled_color", MUTED)
	_states(b, "slot", 0.62, 22.0)
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		action.call())
	return b


## Mot dong bat / tat: ky hieu, ten, cong tac.
static func switch_row(sym: String, text: String, is_on: Callable, flip: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 120)
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, box(Color(INK, 0.92 if state != "pressed" else 1.0), 26, 4, Color(MUTED, 0.35)))
	springy(b, 0.97)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 32
	row.offset_right = -24
	row.add_theme_constant_override("separation", 26)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var pic := icon("kit/sym_" + sym, 56)
	row.add_child(pic)
	var l := label(text, 42, BONE, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var knob := icon("kit/switch_on", 0)
	knob.custom_minimum_size = Vector2(146, 70)
	row.add_child(knob)
	var show := func() -> void:
		var on: bool = is_on.call()
		knob.texture = sheet("switch_on" if on else "switch_off")
		pic.self_modulate = TEAL if on else MUTED
	show.call()
	b.pressed.connect(func() -> void:
		flip.call()
		Sfx.play("tap")
		show.call())
	return b


## Thanh do: nen toi, ruot mau, khung de len tren.
static func bar(canvas: CanvasItem, id: String, rect: Rect2, value: float, fill := "") -> Rect2:
	var frame := kit(id)
	var r := frame.inside(rect)
	canvas.draw_rect(r, Color(0.09, 0.075, 0.08))
	if value > 0.004 and fill != "":
		canvas.draw_style_box(kit("fill_" + fill, r.size.y / 47.0), Rect2(r.position, Vector2(maxf(r.size.x * value, r.size.y * 0.6), r.size.y)))
	canvas.draw_style_box(frame, rect)
	return r


## Mui ten dong nhap nho, chi vao thu dang can bam.
static func pointer(size := 78.0) -> TextureRect:
	var p := icon("kit/mark_arrow", size)
	p.size = Vector2(size, size)
	p.ready.connect(func() -> void:
		var y := p.position.y
		var t := p.create_tween().set_loops()
		t.tween_property(p, "position:y", y - 16.0, 0.45).set_trans(Tween.TRANS_SINE)
		t.tween_property(p, "position:y", y, 0.45).set_trans(Tween.TRANS_SINE))
	return p


## `now`: nap ngay tai cho (sanh, luc mo game), khong thi nap o luong phu.
static func picture(id: String, dim := 0.0, now := false) -> Control:
	var r := Late.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.self_modulate = Color.WHITE.darkened(dim)
	r.set_meta("back", true)
	if now or not id.begins_with("bg_"):
		r.texture = tex(id)
		r.set_process(false)
	elif r.want("res://assets/ui/%s.jpg" % id):      # chua nap xong: to nen toi truoc, tranh hien dan len
		var base := ColorRect.new()
		base.color = Color(0.10, 0.085, 0.095)
		base.set_anchors_preset(Control.PRESET_FULL_RECT)
		base.mouse_filter = Control.MOUSE_FILTER_IGNORE
		base.set_meta("back", true)
		base.add_child(r)
		return base
	return r


static func icon(id: String, size: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Thu khung giua `box` cho bang `inside` vua cho cao `room`, nam giua cho do. Khung giua no theo noi dung nen khong tu biet
## minh qua cao, `room` phai do tu man hinh. `k`: ti le cua hieu ung bat ra.
static func squeeze(box: Control, inside: Control, room: float, k := 1.0) -> void:
	var s := minf(1.0, minf((box.size.x - 16.0) / maxf(inside.size.x, 1.0), room * 0.965 / maxf(inside.size.y, 1.0))) * k
	var mid := box.size.y * 0.5
	box.pivot_offset = Vector2(box.size.x * 0.5, mid if absf(1.0 - s) < 0.001 else (room * 0.5 - mid * s) / (1.0 - s))
	box.scale = Vector2.ONE * s


static func center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func label(text: String, size: int, color := BONE, strong := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", step(size))
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_override("font", (title() if size >= 50 else bold()) if strong else font())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, action: Callable, primary := false, sym := "") -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 128)
	b.add_theme_font_override("font", bold())
	b.add_theme_font_size_override("font_size", 46)
	var id := "button_gold" if primary else "button_iron"
	var ink := INK if primary else BONE
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, ink)
	b.add_theme_color_override("font_disabled_color", Color(MUTED, 0.95))
	b.add_theme_stylebox_override("normal", art(id, 52, 30))
	b.add_theme_stylebox_override("hover", art(id, 52, 30, Color(1.08, 1.08, 1.08)))
	b.add_theme_stylebox_override("pressed", art(id, 52, 30, Color(0.75, 0.75, 0.75)))
	b.add_theme_stylebox_override("disabled", art("button_iron", 52, 30, Color(0.72, 0.72, 0.74)))
	springy(b)
	if sym != "":
		face(b, sheet("sym_" + sym), 58.0, 22, true)
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		action.call())
	return b


## Hinh va chu cua nut nam giua nut nhu mot khoi. Nut san cua Godot chi canh giua phan chu con lai sau hinh nen bi lech.
## Chu that cua nut van giu (trong suot) de nut tu tinh do rong; `tinted`: hinh la ky hieu mot mau, to theo mau chu.
static func face(b: Button, pic: Texture2D, wide: float, gap := 14, tinted := false) -> void:
	b.icon = null
	var ink := b.get_theme_color("font_color")
	var off := b.get_theme_color("font_disabled_color")
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, Color.TRANSPARENT)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var s := b.get_theme_stylebox(state)      # chua cho cho hinh, chia deu hai ben
		s.content_margin_left += (wide + gap) * 0.5
		s.content_margin_right += (wide + gap) * 0.5
	var row := HBoxContainer.new()
	row.name = "Face"
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", gap)
	b.add_child(row)
	var i := TextureRect.new()
	i.texture = pic
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.custom_minimum_size = Vector2(wide, wide)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(i)
	var l := label("", 42, ink, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_FILL
	row.add_child(l)
	b.draw.connect(func() -> void:
		var tone := off if b.disabled else ink
		l.text = b.text
		l.visible = b.text != ""
		if l.get_theme_font_size("font_size") != b.get_theme_font_size("font_size"):
			l.add_theme_font_size_override("font_size", b.get_theme_font_size("font_size"))
		if l.get_theme_color("font_color") != tone:
			l.add_theme_color_override("font_color", tone)
		i.modulate = tone if tinted else Color(0.6, 0.6, 0.65) if b.disabled else Color.WHITE)


static func star(canvas: CanvasItem, at: Vector2, radius: float, on: bool) -> void:
	canvas.draw_texture_rect(tex("icon_star" if on else "icon_star_empty"), Rect2(at - Vector2.ONE * radius * 1.15, Vector2.ONE * radius * 2.3), false, Color.WHITE if on else Color(1, 1, 1, 0.65))


## Khoang tranh tai tho / thanh he thong, tinh theo toa do giao dien.
static func safe_top(node: Node) -> float:
	if notch >= 0.0:
		return notch
	if not OS.has_feature("mobile"):
		return 0.0
	var win := DisplayServer.window_get_size()
	return DisplayServer.get_display_safe_area().position.y * node.get_viewport().get_visible_rect().size.y / maxf(win.y, 1.0)
