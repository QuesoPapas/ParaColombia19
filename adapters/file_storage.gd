extends RefCounted
var path: String
func _init(location: String = "user://paracolombia19.json") -> void: path = location
func read_text() -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
func write_text(text: String) -> bool:
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null: return false
	file.store_string(text)
	file.flush()
	var error = file.get_error()
	file.close()
	if error != OK: return false
	if FileAccess.file_exists(path):
		if DirAccess.copy_absolute(path, path + ".bak") != OK: return false
	return DirAccess.rename_absolute(path + ".tmp", path) == OK
