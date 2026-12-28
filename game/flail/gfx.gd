extends RefCounted
## Muc do hoa cua tran danh. May khong kip thi tu ha tung nac va nho lai cho lan sau; mot tuan sau thu len lai mot nac.
## Tep ghi "2" la nguoi choi tu chon, "2.20450" la may tu ha vao ngay 20450, "1.20450.1" la da ha thu ma khong nhanh hon: tuan nay thoi.
## Chu, nut va hinh 2D khong nam trong nay: muc nao cung ve dung do net cua man hinh.

## [do net canh 3D, sai so cho phep cua mo hinh rut gon (diem anh), linh co do bong, co bong nang, khu rang cua]
## Xuong nac thi bo bong do truoc, khu rang cua sau cung (may dien thoai lam viec nay gan nhu khong ton), do net giam it thoi.
const LEVELS := [[1.0, 1.0, true, true, Viewport.MSAA_2X], [0.85, 2.5, true, true, Viewport.MSAA_2X], [0.78, 4.0, false, true, Viewport.MSAA_2X], [0.70, 6.0, false, false, Viewport.MSAA_DISABLED]]
const WIDE := 1080.0                     ## do net tinh theo man hinh rong chung nay: man nho hon thi ve du net, man lon hon thi khong ve thua
const FILE := "user://gfx.txt"

const RETRY := 7                         ## sau bay nhieu ngay thi thu len lai
const REST := 4000                       ## hai lan ha cach nhau it nhat bay nhieu mili giay

static var level := -1
static var _at := -REST
static var _eye: Watch                   ## dang co ong canh nay thi chi minh no duoc ha, hai noi cung ha la tut hai nac mot luc
static var _held := false                ## da ha thu ma khong nhanh hon: nghen o cho khac, dung ha nua
static var _mean := 0.0                  ## khung trung binh truoc lan ha gan nhat, de tran sau so xem ha co duoc gi khong


static func current() -> Array:
	if level < 0:
		_smooth()
		_held = false
		var best := 1 if OS.has_feature("mobile") else 0
		level = best
		var room := int(OS.get_memory_info().get("physical", -1))
		if best == 1 and room > 0 and room < 4200000000:
			level = 2                    # may it bo nho thuong yeu: khoi dau nhe luon, khong bat tran dau chay cham de do
		if FileAccess.file_exists(FILE):
			var was := FileAccess.get_file_as_string(FILE).split(".")
			level = clampi(int(was[0]), best, LEVELS.size() - 1)
			if was.size() > 1 and absi(Progress.today() - int(was[1])) >= RETRY:
				if level > best:
					level -= 1           # hom do co the may dang nong hay dang tai do
					_write()
			else:
				_held = was.size() > 2
	return LEVELS[level]


## Hinh 2D co ban thu nho san: o nho thi lay ban nho, khoi rang cua va lap lanh. Chu khong doi vi phong chu khong co ban thu nho.
static func _smooth() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root:
		tree.root.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func apply(view: Viewport, sun: DirectionalLight3D) -> void:
	var o := current()
	var wide: float = maxf(1.0, view.get("size").x)
	var k := clampf(o[0] * WIDE / wide, 0.5, 1.0)
	view.scaling_3d_scale = k
	view.texture_mipmap_bias = clampf(log(k) / log(2.0) - 0.3, -1.0, 0.0)      # ve nho roi phong len van lay hinh ro nhu ve du
	view.msaa_3d = o[4]
	light(view, sun)
	if sun:
		if not sun.has_node("Watch") and DisplayServer.get_name() != "headless":
			var w := Watch.new()
			w.name = "Watch"
			w.sun = sun
			sun.add_child(w)


## Phan doi duoc ngay giua tran. Do net va khu rang cua thi khong: doi luc dang hien la lop nut va thanh mau bi ve sai mau
## hay mat han mot thoang (thay ro tren Android), nen hai thu do doi canh sau dung luc cua con che man hinh.
static func light(view: Viewport, sun: DirectionalLight3D) -> void:
	view.mesh_lod_threshold = current()[1]
	if sun:
		sun.shadow_enabled = current()[3]


## Ha mot nac; tra ve false khi da thap nhat, hoac vua ha xong va chua kip thay tac dung.
static func lower() -> bool:
	return false if is_instance_valid(_eye) and _eye.is_inside_tree() and _eye.is_processing() else _drop()


static func _drop() -> bool:
	current()
	if _held or level >= LEVELS.size() - 1 or Time.get_ticks_msec() - _at < REST:
		return false
	_at = Time.get_ticks_msec()
	level += 1
	_write()
	return true


static func _write() -> void:
	if not Progress.keep:                # dang chay thu
		return
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string("%d.%d%s" % [level, Progress.today(), ".1" if _held else ""])


## Dem khung cham trong tran, nam duoi den mat troi nen canh nao goi apply() cung duoc canh chung.
## Do bang dong ho that: luc game co y cham lai khong bi tinh nham.
class Watch extends Node:
	const SPAN := 3.0                    ## moi lan xet mot quang chung nay giay
	const SHARE := 0.25                  ## phan tu so khung bi cham la qua suc
	var sun: DirectionalLight3D
	var line := 21500                    ## khung dai hon day (micro giay) la cham
	var last := 0
	var skip := 2.0                      ## bo qua luc moi vao, may con dang nap
	var time := 0.0
	var all := 0
	var slow := 0

	func _ready() -> void:
		(load("res://game/flail/gfx.gd") as GDScript)._eye = self
		process_mode = PROCESS_MODE_ALWAYS
		var hz := DisplayServer.screen_get_refresh_rate()
		if hz > 10.0 and hz < 55.0:      # man hinh dang bi khoa 30 hay 48 hinh
			line = int(1300000.0 / hz)

	func _process(_delta: float) -> void:
		var now := Time.get_ticks_usec()
		var gap := now - last
		last = now
		if gap > 250000:                 # vua an app, vua doi canh
			return
		if skip > 0.0:
			skip -= gap / 1000000.0
			return
		time += gap / 1000000.0
		all += 1
		slow += int(gap > line)
		if time >= SPAN:
			judge(time / all, float(slow) / all)
			time = 0.0
			all = 0
			slow = 0

	func judge(mean: float, share: float) -> void:
		var G := load("res://game/flail/gfx.gd") as GDScript
		if share < SHARE:
			return
		if G._mean > 0.0 and mean > G._mean * 0.94:      # lan truoc ha ma khong nhanh hon: nghen o cho khac, tra lai cho dep roi thoi
			G.level -= 1
			G._held = true
			G._mean = 0.0
			G._write()
		elif G._drop():
			G._mean = mean
		else:
			return
		G.light(get_viewport(), sun)
		set_process(false)               # moi tran nhieu nhat mot nac: phan lon thay doi phai doi tran sau moi co tac dung
