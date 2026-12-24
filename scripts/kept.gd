extends RefCounted
## "Saved" on a phone is saved. In a browser a file first lives in memory, and the browser puts it away a moment later,
## so a tab closed too soon loses it. This asks the browser's own storage until it holds exactly what was written.
##   var k := Kept.new(); k.ask(path, text)   then k.state() every so often: PENDING, YES or NO

enum { PENDING, YES, NO }

static var _count := 0
var web := OS.has_feature("web")
var _id := 0

const ASK := """(function (file, want, id) {
	var tries = 0;
	window.wmAsk = id;
	function again() {
		if (window.wmAsk !== id) return;
		if (++tries < 80) setTimeout(look, 250); else window.wmKept = -id;
	}
	function look() {
		try {
			var o = indexedDB.open('/userfs');
			o.onerror = again;
			o.onsuccess = function () {
				var db = o.result;
				if (!db.objectStoreNames.contains('FILE_DATA')) { db.close(); return again(); }
				var q = db.transaction('FILE_DATA').objectStore('FILE_DATA').get(file);
				q.onerror = function () { db.close(); again(); };
				q.onsuccess = function () {
					db.close();
					var e = q.result;
					if (e && e.contents && new TextDecoder().decode(e.contents) === want) {
						if (window.wmAsk === id) window.wmKept = id;
					} else again();
				};
			};
		} catch (err) { again(); }
	}
	look();
})(%s, %s, %d);"""


func ask(path: String, text: String) -> void:
	if not web:
		return
	_count += 1
	_id = _count
	JavaScriptBridge.eval(ASK % [JSON.stringify(ProjectSettings.globalize_path(path)), JSON.stringify(text), _id], true)


func state() -> int:
	if not web:
		return YES
	return answer(JavaScriptBridge.eval("window.wmKept || 0", true))


## The browser names the newest save it holds, or minus that number if it gave up.
func answer(v: Variant) -> int:
	if not (v is float or v is int):
		return PENDING
	return YES if int(v) == _id else NO if int(v) == -_id else PENDING
