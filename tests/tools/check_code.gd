extends SceneTree
## Nap moi tep .gd trong game/ de bat loi cu phap. tests/all.sh goi tep nay truoc tien.
func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var bad := 0
	var all := _find("res://game")
	for f in all:
		var s := load(f) as GDScript
		if s == null or not s.can_instantiate():
			bad += 1
			print("HONG: ", f)
	print("%d dat, %d hong" % [all.size() - bad, bad])
	quit(1 if bad else 0)


func _find(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_find(dir.path_join(d)))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	return out
