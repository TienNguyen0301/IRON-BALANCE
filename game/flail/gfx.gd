extends RefCounted
## Muc do hoa cua tran danh. May khong kip thi tu ha tung nac va nho lai cho lan sau.

## [do net canh 3D, sai so cho phep cua mo hinh rut gon (diem anh), linh co do bong, co bong nang]
const LEVELS := [[1.0, 1.0, true, true], [0.85, 2.5, true, true], [0.72, 4.0, false, true], [0.6, 6.0, false, false]]
const FILE := "user://gfx.txt"

static var level := -1


static func current() -> Array:
	if level < 0:
		level = 1 if OS.has_feature("mobile") else 0
		if FileAccess.file_exists(FILE):
			level = clampi(int(FileAccess.get_file_as_string(FILE)), level, LEVELS.size() - 1)
	return LEVELS[level]


static func apply(view: Viewport, sun: DirectionalLight3D) -> void:
	var o := current()
	view.scaling_3d_scale = o[0]
	view.mesh_lod_threshold = o[1]
	if sun:
		sun.shadow_enabled = o[3]


## Ha mot nac; tra ve false khi da thap nhat.
static func lower() -> bool:
	current()
	if level >= LEVELS.size() - 1:
		return false
	level += 1
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(str(level))
	return true
