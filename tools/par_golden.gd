extends SceneTree
## Golden par fixture: the solver's results for every stored puzzle plus cheap derived cases (small caps, fallbacks),
## recorded once with the reference solver, with the type of every field.
## --write records tests/fixtures/par_golden.json and refuses to replace it without --force; --compare re-solves and
## compares field by field, exit 1 on any difference. Never rewrite the fixture to make a compare pass.
##   godot --headless --path . -s res://tools/par_golden.gd -- --compare

const FIXTURE := "res://tests/fixtures/par_golden.json"
const SOURCES := ["res://data/daily.json", "res://data/practice.json"]
const USAGE := "usage: -- --compare | --write [--force]"

# set at the very end of _write and _compare; a script error stops the function early and must not exit 0
var _finished := false


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var write := args.size() >= 1 and args[0] == "--write"
	var force := args.size() == 2 and args[1] == "--force"
	if not (args == PackedStringArray(["--compare"]) or (write and (args.size() == 1 or force))):
		printerr(USAGE)
		quit(1)
		return
	if write and FileAccess.file_exists(FIXTURE) and not force:
		printerr("%s exists; the fixture is recorded once with the reference solver (--force to replace)" % FIXTURE)
		quit(1)
		return
	var t0 := Time.get_ticks_msec()
	var now := _results()
	if now.is_empty():
		printerr("no stored puzzles found")
		quit(1)
		return
	var code := _write(now) if write else _compare(now)
	print("par_golden: %d cases in %.1f s" % [now.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	if not _finished:
		printerr("par_golden stopped early")
	quit(code if _finished else 1)


# id "<file>/<key>/<level>[/<case>]" -> recorded result
func _results() -> Dictionary:
	var out := {}
	var i := 0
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
				var id := "%s/%s/%d" % [src.get_file().get_basename(), key, level]
				var cases := _cases(set[level], level, i)
				for name: String in cases:
					out[id if name.is_empty() else id + "/" + name] = _record(cases[name])
				i += 1
	return out


# type of every field taken before json flattens ints, bools and packed arrays
func _record(r: Dictionary) -> Dictionary:
	var types := {}
	for field in r:
		types[field] = type_string(typeof(r[field]))
	var out := r.duplicate()
	if out.has("path"):
		out.path = Array(out.path)
	out["types"] = types
	return out


# name -> result; "" is the stored puzzle with the state cap of ShiftGenerator.generate; "cap N" caps below the states
# that search needed: half (capped, no par) and one less (cap hit in the goal layer)
func _cases(raw: Dictionary, _level: int, _i: int) -> Dictionary:
	var b := ShiftBoard.from_dict(raw.board)
	var r := ShiftSolver.solve(b, 60000)
	var half: int = maxi(1, r.states / 2)
	var last: int = r.states - 1
	return {
		"": r,
		"cap %d" % half: ShiftSolver.solve(b, half),
		"cap %d" % last: ShiftSolver.solve(b, last),
	}


func _write(now: Dictionary) -> int:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FIXTURE.get_base_dir()))
	var f := FileAccess.open(FIXTURE, FileAccess.WRITE)
	if f == null:
		printerr("cannot write " + FIXTURE)
		return 1
	# one case per line, sorted, for readable diffs
	var ids := now.keys()
	ids.sort()
	var lines := PackedStringArray()
	for id in ids:
		lines.append("\t%s: %s" % [JSON.stringify(id), JSON.stringify(now[id])])
	f.store_string("{\n" + ",\n".join(lines) + "\n}\n")
	print("wrote " + FIXTURE)
	_finished = true
	return 0


func _compare(now: Dictionary) -> int:
	var golden: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	if not golden is Dictionary:
		printerr("cannot read %s; record it with --write on the reference solver" % FIXTURE)
		return 1
	# json round trip so values compare like the parsed fixture; types are checked through the types field
	now = JSON.parse_string(JSON.stringify(now))
	var diffs := 0
	for id in golden:
		if not now.has(id):
			print("DIFF %s: in fixture, not in data" % id)
			diffs += 1
			continue
		for field in golden[id]:
			if not now[id].has(field) or _differs(now[id][field], golden[id][field]):
				print("DIFF %s %s: golden %s, now %s" % [id, field, golden[id][field], now[id].get(field)])
				diffs += 1
		for field in now[id]:
			if not golden[id].has(field):
				print("DIFF %s %s: not in fixture" % [id, field])
				diffs += 1
	# puzzles added after the fixture are no solver change
	var added := now.keys().filter(func(id: String) -> bool: return not golden.has(id)).size()
	print("par_golden: %d differences, %d cases newer than the fixture" % [diffs, added])
	_finished = true
	return 1 if diffs > 0 else 0


# type first: != between different json types is a script error, not true
func _differs(a: Variant, b: Variant) -> bool:
	return typeof(a) != typeof(b) or a != b
