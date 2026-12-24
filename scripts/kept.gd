extends RefCounted
## "Saved" on a phone is saved. In a browser a file first lives in memory, and the browser puts it away a moment later,
## so a tab closed too soon loses it. This asks the browser's own storage until it holds exactly what was written.
##   var k := Kept.new(); k.ask(path, text)   then k.state() every so often: PENDING, YES or NO
## text "" asks for an emptied file. One answer per question: after YES or NO nothing late can change it.

enum { PENDING, YES, NO }

const GIVE_UP_MS := 20000           # by the clock, whatever the storage does: a request that never answers counts too
static var _count := 0
var web := OS.has_feature("web")
var _id := 0

const ASK := """(function (file, want, id, giveUp) {
	var done = false;
	window.wmAsk = id;
	function finish(answer) {
		if (done) return;
		done = true;
		clearTimeout(deadline);
		if (window.wmAsk === id) window.wmKept = answer;
	}
	var deadline = setTimeout(function () { finish(-id); }, giveUp);
	function again() {
		if (window.wmAsk !== id) finish(0);
		if (!done) setTimeout(look, 250);
	}
	function look() {
		if (done) return;
		try {
			var o = indexedDB.open('/userfs');
			o.onerror = again;
			o.onsuccess = function () {
				var db = o.result;
				if (done || !db.objectStoreNames.contains('FILE_DATA')) { db.close(); return again(); }
				var q = db.transaction('FILE_DATA').objectStore('FILE_DATA').get(file);
				q.onerror = function () { db.close(); again(); };
				q.onsuccess = function () {
					db.close();
					var e = q.result;
					if (e && e.contents && new TextDecoder().decode(e.contents) === want) finish(id); else again();
				};
			};
		} catch (err) { again(); }
	}
	look();
})(%s, %s, %d, %d);"""


func ask(path: String, text: String) -> void:
	_count += 1
	_id = _count
	if web:
		JavaScriptBridge.eval(ASK % [JSON.stringify(ProjectSettings.globalize_path(path)), JSON.stringify(text), _id, GIVE_UP_MS], true)


## Nothing was written, so there is nothing to wait for.
func rest() -> void:
	_id = 0


func state() -> int:
	if not web or _id == 0:
		return YES
	return answer(JavaScriptBridge.eval("window.wmKept || 0", true))


## The browser names the newest save it holds, or minus that number if it gave up.
func answer(v: Variant) -> int:
	if not (v is float or v is int):
		return PENDING
	return YES if int(v) == _id else NO if int(v) == -_id else PENDING


## Tells the page what is on screen, so tools/web_save_check.mjs can check what a player would read.
func show(name: String, value: Variant) -> void:
	if web:
		JavaScriptBridge.eval("(window.wmShown = window.wmShown || {})[%s] = %s;" % [JSON.stringify(name), JSON.stringify(value)], true)
