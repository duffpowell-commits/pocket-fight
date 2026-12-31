extends Node
## Autoload "Save": the run in progress, one JSON file. Games call Save.write(state) at every
## checkpoint and the game scene calls it again on pause and when the phone sends the app to
## the background (a call, a notification, the home button). Title shows CONTINUE when
## Save.exists(). GAME OVER calls Save.clear().
##
## Writes go to a temp file first, are read back, and only then take the real one's place in one step.
## So a kill, a full disk or a failed write leaves the last good save as it was, and write() says false.

const VERSION := 1
var path := "user://run.json"
## A browser copies files to its storage a moment later, and trips over one that vanished in between: the copy fails and the
## old save comes back next time. So there an ended save is overwritten with NOTHING, not removed. That counts as no save.
## It has to be written: just emptying a file leaves its time as it was there, and the browser only copies files whose time changed.
const NOTHING := "{}"
const MOST_ASIDE := 9               # newer saves kept side by side. More than that and it stops saving rather than lose one.
var empties := OS.has_feature("web")
var last_text := ""                 # what the last good write() put in the file


func exists() -> bool:
	return FileAccess.file_exists(path) and not FileAccess.get_file_as_string(path) in ["", NOTHING]


## Returns false, and leaves the last good save alone, if anything goes wrong on the way.
func write(state: Dictionary) -> bool:
	var data := state.duplicate(true)
	data["_version"] = VERSION
	data["_saved_at"] = Time.get_unix_time_from_system()
	var text := JSON.stringify(data)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("save failed: %s" % error_string(FileAccess.get_open_error()))
		_drop(tmp)                  # whatever is in the way, so the next try can work
		return false
	var ok := _put(f, text)
	f.close()
	if not ok or FileAccess.get_file_as_string(tmp) != text:      # read it back: a cut-short file never replaces a whole one
		push_warning("save failed: the new file didn't come out whole")
		_drop(tmp)
		return false
	if not _put_aside():
		push_warning("save failed: a newer save is in the way and couldn't be put aside")
		_drop(tmp)
		return false
	var err := _swap(tmp, path)
	if err != OK:
		push_warning("save failed: %s" % error_string(err))
		_drop(tmp)
		return false
	last_text = text
	return true


## A save from a newer version of the game (you went back to an older one) holds things this one can't read. Keep it beside the new one.
## False if there is one and it isn't safely kept: then nothing may be written over it. Another one already put aside is left as it is.
func _put_aside() -> bool:
	if not exists():
		return true
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not j.data is Dictionary:
		return true
	var v: Variant = j.data.get("_version")
	if not v is float or v <= VERSION:
		return true
	var whole := FileAccess.get_file_as_bytes(path)
	for i in MOST_ASIDE:
		var to := "%s.v%d%s" % [path, v, "" if i == 0 else ".%d" % (i + 1)]
		if FileAccess.file_exists(to):
			if FileAccess.get_file_as_bytes(to) == whole:
				return true         # put aside before
			continue                # a different one: next name
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(to)) == OK \
				and FileAccess.get_file_as_bytes(to) == whole:      # read back, like every save
			return true
		if FileAccess.file_exists(to):
			_drop(to)               # half a copy is no copy
		return false
	return false


func _put(f: FileAccess, text: String) -> bool:
	if not f.store_string(text):
		return false
	f.flush()                       # a full disk only shows here
	return f.get_error() == OK


## The rename takes the old file's place in one step. Never remove the old save first: a kill in between loses both.
func _swap(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))


func _drop(tmp: String) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


## The saved state, or {} if there's none (or it's unreadable).
func read() -> Dictionary:
	if not exists():
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK or typeof(j.data) != TYPE_DICTIONARY:
		return {}
	return _migrate(j.data)


## Forget the save. False, with the save left as it was, if that couldn't be done. An emptied file still has to reach the
## browser's storage: ask scripts/kept.gd for NOTHING to know when it has.
func clear() -> bool:
	if not FileAccess.file_exists(path):
		return true
	if empties:
		if _empty() and not exists():
			return true
		push_warning("couldn't empty the save, so it stays: %s" % error_string(FileAccess.get_open_error()))
		return false                # never remove it instead: that is what trips the browser's copy
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK


## Forget several saves together, or none of them: when one won't go, the ones before it come back as they were.
static func clear_all(paths: Array) -> bool:
	var s: Node = load("res://scripts/save_game.gd").new()
	var was := {}
	var ok := true
	for p: String in paths:
		s.path = p
		var had := FileAccess.get_file_as_bytes(p) if s.exists() else PackedByteArray()
		if not s.clear():
			ok = false
			break
		if not had.is_empty():
			was[p] = had
	if not ok:
		for p: String in was:
			var f := FileAccess.open(p, FileAccess.WRITE)
			if f != null:
				f.store_buffer(was[p])
				f.close()
	s.free()
	return ok


func _empty() -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	var ok := _put(f, NOTHING)
	f.close()
	return ok


## Old saves keep loading: bump VERSION and upgrade here when the save format changes.
func _migrate(d: Dictionary) -> Dictionary:
	return d
