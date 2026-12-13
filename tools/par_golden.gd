extends SceneTree
## Golden par fixture: the solver's result for every stored puzzle, recorded once with the reference solver.
## --write records tests/fixtures/par_golden.json; --compare re-solves and compares field by field, exit 1 on any
## difference. Never rewrite the fixture to make a compare pass.
##   godot --headless --path . -s res://tools/par_golden.gd -- --compare

const FIXTURE := "res://tests/fixtures/par_golden.json"
const SOURCES := ["res://data/daily.json", "res://data/practice.json"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0] in ["--write", "--compare"]:
		printerr("usage: -- --write | --compare")
		quit(1)
		return
	var t0 := Time.get_ticks_msec()
	var now := _results()
	if now.is_empty():
		printerr("no stored puzzles found")
		quit(1)
		return
	var code := _write(now) if args[0] == "--write" else _compare(now)
	print("par_golden: %d puzzles in %.1f s" % [now.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	quit(code)


# id "<file>/<key>/<level>" -> solver result with the path as a plain array
func _results() -> Dictionary:
	var out := {}
	for src in SOURCES:
		if not FileAccess.file_exists(src):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(src))
		if not data is Dictionary:
			printerr("cannot read " + src)
			return {}
		for key in data:
			var set: Array = data[key]
			for level in set.size():
				var r := _solve(set[level], level)
				r.path = Array(r.path)
				out["%s/%s/%d" % [src.get_file().get_basename(), key, level]] = r
	return out


# state cap as in ShiftGenerator.generate
func _solve(raw: Dictionary, _level: int) -> Dictionary:
	return ShiftSolver.solve(ShiftBoard.from_dict(raw.board), 60000)


func _write(now: Dictionary) -> int:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FIXTURE.get_base_dir()))
	var f := FileAccess.open(FIXTURE, FileAccess.WRITE)
	if f == null:
		printerr("cannot write " + FIXTURE)
		return 1
	# one puzzle per line, sorted, for readable diffs
	var ids := now.keys()
	ids.sort()
	var lines := PackedStringArray()
	for id in ids:
		lines.append("\t%s: %s" % [JSON.stringify(id), JSON.stringify(now[id])])
	f.store_string("{\n" + ",\n".join(lines) + "\n}\n")
	print("wrote " + FIXTURE)
	return 0


func _compare(now: Dictionary) -> int:
	var golden: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	if not golden is Dictionary:
		printerr("cannot read %s; record it with --write on the reference solver" % FIXTURE)
		return 1
	# json round trip so numbers compare like the parsed fixture
	now = JSON.parse_string(JSON.stringify(now))
	var diffs := 0
	for id in golden:
		if not now.has(id):
			print("DIFF %s: in fixture, not in data" % id)
			diffs += 1
			continue
		for field in golden[id]:
			if not now[id].has(field) or now[id][field] != golden[id][field]:
				print("DIFF %s %s: golden %s, now %s" % [id, field, golden[id][field], now[id].get(field)])
				diffs += 1
		for field in now[id]:
			if not golden[id].has(field):
				print("DIFF %s %s: not in fixture" % [id, field])
				diffs += 1
	# puzzles added after the fixture are no solver change
	var added := now.keys().filter(func(id: String) -> bool: return not golden.has(id)).size()
	print("par_golden: %d differences, %d puzzles newer than the fixture" % [diffs, added])
	return 1 if diffs > 0 else 0
