extends RefCounted
## "Saved" on a phone is saved. In a browser a file first lives in memory, and the browser puts it away a moment later,
## so a tab closed too soon loses it. This asks the browser's own storage what it really holds. Two separate questions:
##   1. Is this save kept?   var k := Kept.new(); k.ask(path, text, since); k.state()   Every save asks anew.
##   2. Is the old fight gone?   Kept.clearing(path, since, worked); Kept.clear_state()   One question for the whole game. It is
##      about the fight, not about a save, so autosaves, scene changes and a slow browser can't mix it up.
## `since` is Kept.now() from just before the file was changed. The browser keeps each file's time with it, and only a file at
## least that new counts: an older one, even an empty one, can still be overtaken by a copy that's on its way.
## All answers are PENDING, YES or NO.

enum { PENDING, YES, NO }

const GIVE_UP_MS := 20000           # by the clock, whatever the storage does: a request that never answers counts too


## The real page. Tests put a stand-in at `page` instead.
class Page:
	const JS := """(function (key, id, file, want, since, giveUp) {
		var ask = window.wmAsk = window.wmAsk || {}, kept = window.wmKept = window.wmKept || {};
		var done = false, round = 0;
		ask[key] = id;
		function finish(answer) {
			if (done) return;
			done = true;
			clearInterval(timer);
			clearTimeout(deadline);
			if (ask[key] === id) kept[key] = answer;
		}
		function right(e) {                                  // want null = whatever it is, as long as it's new enough
			return e && e.contents && Number(e.timestamp) >= since && (want === null || new TextDecoder().decode(e.contents) === want);
		}
		function look() {
			if (done) return;
			if (ask[key] !== id) return finish(0);
			var mine = ++round;
			try {
				var o = indexedDB.open('/userfs');
				o.onsuccess = function () {
					var db = o.result;
					if (done || !db.objectStoreNames.contains('FILE_DATA')) return db.close();
					var q = db.transaction('FILE_DATA').objectStore('FILE_DATA').get(file);
					q.onsuccess = function () {
						db.close();
						if (right(q.result)) finish(id);
						else if (mine === round) setTimeout(look, 250);
					};
				};
			} catch (err) { }
		}
		var timer = setInterval(look, 5000);                 // also when a request never answered
		var deadline = giveUp ? setTimeout(function () { finish(-id); }, giveUp) : 0;
		look();
	})(%s, %d, %s, %s, %d, %d);"""

	func ask(key: String, id: int, path: String, want: Variant, since: int, give_up: int) -> void:
		JavaScriptBridge.eval(JS % [JSON.stringify(key), id, JSON.stringify(ProjectSettings.globalize_path(path)), JSON.stringify(want), since, give_up], true)

	## The newest question of that key that got a yes, or minus its number if the page gave up on it.
	func answer(key: String) -> Variant:
		return JavaScriptBridge.eval("(window.wmKept || {})[%s] || 0" % JSON.stringify(key), true)

	## A note in the page's own small storage is there the moment it's written. Only if it still says what it said when we looked (`was`): another tab
	## may have got in between.
	func hold(path: String, text: String, was: Variant) -> void:
		var put := "s.setItem(k, %s)" % JSON.stringify(text) if text != "" else "s.removeItem(k)"
		JavaScriptBridge.eval("(function (k, was) { try { var s = localStorage; if ((s.getItem(k) || '') === was) %s; } catch (e) { } })(%s, %s)" % [put,
			JSON.stringify("wildmade:" + path), JSON.stringify(was)], true)

	func held(path: String) -> Variant:
		return JavaScriptBridge.eval("(function () { try { return localStorage.getItem(%s) || ''; } catch (e) { return ''; } })()" % JSON.stringify("wildmade:" + path), true)

	func show(name: String, value: Variant) -> void:
		JavaScriptBridge.eval("(window.wmShown = window.wmShown || {})[%s] = %s;" % [JSON.stringify(name), JSON.stringify(value)], true)


static var page: RefCounted = Page.new() if OS.has_feature("web") else null
static var _count := 0


## The time a file changed now would get, in milliseconds.
static func now() -> int:
	return roundi(Time.get_unix_time_from_system() * 1000.0)


static func _read(v: Variant, id: int) -> int:
	if not (v is float or v is int):
		return PENDING
	return YES if int(v) == id else NO if int(v) == -id else PENDING


## Tells the page what is on screen, so tools/web_save_check.mjs can check what a player would read.
static func show(name: String, value: Variant) -> void:
	if page != null:
		page.show(name, value)


# ---------------------------------------------------------------- close the tab while it says "Saving..."
# The browser takes seconds to put a file away on a slow machine, and a win is lost if the tab goes before that (Vig, Dec 31 2026, PR 23).
# So the text goes in the page's small storage as well, which has it at once. Its fingerprint goes in front: with one letter of it changed or missing,
# it doesn't count as a save at all.

## `version` is the save version of whoever is writing. Looked at anew every time: another tab may have a newer game in it.
static func hold(path: String, text: String, version: int) -> void:
	if page == null:
		return
	var was: Variant = page.held(path)
	if was is String and _make_room(path, was, version):
		page.hold(path, text.sha256_text() + "\n" + text if text != "" else "", was)


## What the page has of this one, letter for letter as it was written, or "".
static func held(path: String) -> String:
	var raw: Variant = page.held(path) if page != null else ""
	return _whole(raw) if raw is String else ""


static func _whole(raw: String) -> String:
	var text: String = raw.get_slice("\n", 1)
	return text if text != "" and raw == text.sha256_text() + "\n" + text else ""


## One from a newer version of the game moves to a name of its own, in the same storage, so there is no moment
## when the browser has neither. False if it couldn't, and then it has to stay where it is.
static func _make_room(path: String, raw: String, version: int) -> bool:
	var j := JSON.new()
	if j.parse(_whole(raw)) != OK or not j.data is Dictionary or not j.data.get("_version") is float or j.data["_version"] <= version:
		return true
	for i in 9:
		var to := "%s.v%d%s" % [path, j.data["_version"], "" if i == 0 else ".%d" % (i + 1)]
		var there: Variant = page.held(to)
		if there is String and there == "":
			page.hold(to, raw, "")
			there = page.held(to)
		if there is String and there == raw:
			return true
	return false


# ---------------------------------------------------------------- 1. is this save kept?

var _id := 0                        # 0 = nothing asked, nothing to wait for


## One answer per question: after YES or NO nothing late can change it. Store.NOTHING (save_game.gd) asks for an ended one.
func ask(path: String, text: String, since: int) -> void:
	_count += 1
	_id = _count
	if page != null:
		page.ask("save", _id, path, text, since, GIVE_UP_MS)


func state() -> int:
	return YES if page == null or _id == 0 else _read(page.answer("save"), _id)


# ---------------------------------------------------------------- 2. is the old fight gone?
# START OVER and the end of a fight throw the old one away. Until the browser's storage holds the file as it was after that,
# emptied or with the next fight in it, closing the game brings the old one back, so scripts/clear_note.gd says so: in the next fight and on the title.

static var _clear_id := 0           # 0 = no old fight around
static var _clear_ms := 0
static var _refused := false        # the file itself couldn't be emptied, and nothing newer has replaced it


static func clearing(path: String, since: int, worked: bool) -> void:
	_count += 1
	_clear_id = _count
	_clear_ms = Time.get_ticks_msec()
	_refused = not worked
	if page != null:
		page.ask("clear", _clear_id, path, null, since, 0)      # it never gives up: storage that comes back counts


## A newer save has taken the old fight's place in the file.
static func replaced() -> void:
	_refused = false


## YES: gone. PENDING: wait. NO: still there after all that time, or it couldn't even be emptied. A late YES still counts.
static func clear_state() -> int:
	if _clear_id == 0:
		return YES
	if _refused:
		return NO
	if page == null or _read(page.answer("clear"), _clear_id) == YES:
		_clear_id = 0
		return YES
	return NO if Time.get_ticks_msec() - _clear_ms > GIVE_UP_MS else PENDING
