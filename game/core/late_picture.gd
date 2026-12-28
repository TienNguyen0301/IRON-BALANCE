extends TextureRect
## Tranh nen lon nap o luong phu: bam mo trang la trang len ngay, tranh hien ro dan sau vai khung. Nap ngay luc bam thi may dung hinh.

static var _left: Array[String] = []     ## trang da dong truoc khi tranh nap xong: nhat lai sau cho khoi ket bo nho
static var _near: Array[Texture2D] = []  ## giu hai tranh gan nhat, qua lai hai trang khoi nap lai
var path := ""


static func keep(t: Texture2D) -> void:
	_near.erase(t)
	_near.append(t)
	if _near.size() > 2:
		_near.pop_front()


static func forget() -> void:
	_near.clear()


## Tra ve true neu phai doi.
func want(file: String) -> bool:
	for p: String in _left.duplicate():
		if p != file and ResourceLoader.load_threaded_get_status(p) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			ResourceLoader.load_threaded_get(p)
			_left.erase(p)
	if DisplayServer.get_name() == "headless" or ResourceLoader.has_cached(file) or _left.has(file) and ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_LOADED:
		_left.erase(file)
		texture = load(file)
		keep(texture)
		set_process(false)
		return false
	if not _left.has(file) and ResourceLoader.load_threaded_request(file) != OK:
		texture = load(file)
		set_process(false)
		return false
	_left.erase(file)
	path = file
	modulate.a = 0.0
	return true


func _process(_delta: float) -> void:
	if path == "":                       # Godot tu bat lai luc vao cay
		set_process(false)
		return
	match ResourceLoader.load_threaded_get_status(path):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		ResourceLoader.THREAD_LOAD_LOADED:
			texture = ResourceLoader.load_threaded_get(path) as Texture2D
		_:
			texture = load(path)
	path = ""
	set_process(false)
	keep(texture)
	var base := get_parent() as ColorRect
	var t := create_tween()
	t.tween_property(self, "modulate:a", 1.0, 0.14)
	if base:                             # tranh da che kin thi thoi to nen
		t.tween_callback(func() -> void: base.self_modulate.a = 0.0)


func _exit_tree() -> void:
	if path != "" and not _left.has(path):
		_left.append(path)
		path = ""
		set_process(false)
