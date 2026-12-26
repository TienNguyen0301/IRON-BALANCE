class_name GameData
## Doc du lieu man choi va dich tu data/*.json.

const LEVEL_COUNT := 30
const CHAPTERS := ["Cổng Đá", "Hành Lang Xích", "Lò Máy"]


static func chapter(n: int) -> int:
	return clampi((n - 1) / 10, 0, 2)


static func story() -> Dictionary:
	return _read("res://data/story.json")


static func enemies() -> Dictionary:
	return _read("res://data/enemies.json")


static func level(n: int) -> Dictionary:
	return _read("res://data/levels/level_%02d.json" % n)


static func _read(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(data is Dictionary, "Khong doc duoc " + path)
	return data
