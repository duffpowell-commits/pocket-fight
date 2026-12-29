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
	_put_aside()
	var err := _swap(tmp, path)
	if err != OK:
		push_warning("save failed: %s" % error_string(err))
		_drop(tmp)
		return false
	last_text = text
	return true


## A save from a newer version of the game (you went back to an older one) holds things this one can't read. Keep it beside the new one.
func _put_aside() -> void:
	if not exists():
		return
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not j.data is Dictionary:
		return
	var v: Variant = j.data.get("_version")
	if v is float and v > VERSION:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path("%s.v%d" % [path, v]))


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
