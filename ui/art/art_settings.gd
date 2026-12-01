class_name ArtSettings
extends RefCounted
## Look settings in user://settings.json (theme, numbers option), apart from the progress file (kit design 16.5).

const PATH := "user://settings.json"


static func read(path: String = PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return sanitize(null)
	return sanitize(JSON.parse_string(FileAccess.get_file_as_string(path)))


## Writes data merged over the file's current keys, so unknown keys survive.
static func write(data: Dictionary, path: String = PATH) -> bool:
	var raw: Variant = null
	if FileAccess.file_exists(path):
		raw = JSON.parse_string(FileAccess.get_file_as_string(path))
	var out: Dictionary = raw if raw is Dictionary else {}
	out.merge(sanitize(data), true)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(out))
	return true


## Defaults for anything missing, mistyped or unknown; unknown keys kept.
static func sanitize(data: Variant) -> Dictionary:
	var ids := Art.ids()
	var out := {"theme": ids[0], "numbers": false}
	if not data is Dictionary:
		return out
	for k in data:
		if k != "theme" and k != "numbers":
			out[k] = data[k]
	if data.get("theme") is String and str(data.theme) in ids:
		out.theme = data.theme
	if data.get("numbers") is bool:
		out.numbers = data.numbers
	return out
