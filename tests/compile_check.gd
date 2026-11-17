extends Node
## Loads every script and scene so parse errors show up immediately.

var bad := 0


func _ready() -> void:
	await get_tree().process_frame
	for dir in ["res://scripts", "res://scenes"]:
		_scan(dir)
	print("compile check done, problems: %d" % bad)
	get_tree().quit(1 if bad > 0 else 0)


func _scan(path: String) -> void:
	for f in DirAccess.get_files_at(path):
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			var r := ResourceLoader.load(path + "/" + f)
			if r == null:
				bad += 1
				print("FAILED TO LOAD: ", path + "/" + f)
	for d in DirAccess.get_directories_at(path):
		_scan(path + "/" + d)
