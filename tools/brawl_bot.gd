extends SceneTree
## Plays the boar fight with no screen, many times, and says how it went. Three players:
##   good = reads the tells, dodges, goes for one part at a time    masher = only bites, never dodges
##   ok   = dodges about half the time, uses whatever is ready
##   godot --headless --path . --script tools/brawl_bot.gd -- --fights=20 --as=ok
const Sim = preload("res://scripts/brawl_sim.gd")
const Bot = preload("res://scripts/brawl_bot.gd")


func _initialize() -> void:
	var n := 12
	var who := ["good", "ok", "masher"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fights="):
			n = int(a.trim_prefix("--fights="))
		if a.begins_with("--as="):
			who = [a.trim_prefix("--as=")]
	await process_frame
	var sim := Sim.new()
	root.add_child(sim)
	for w in who:
		var won := 0
		var secs := 0.0
		var hp := 0.0
		var broke := {}
		var hits := {}
		var swings := {}
		for i in n:
			sim.rng.seed = 100 + i
			sim.reset()
			var r := Bot.play(sim, w, 100 + i)
			won += 1 if r.won else 0
			secs += r.secs
			hp += sim.pet.f.hp / sim.pet.f.max_hp
			for p: String in r.broke:
				broke[p] = broke.get(p, 0) + 1
			for h: String in r.swings:
				swings[h] = swings.get(h, 0) + r.swings[h]
			for h: String in r.hits:
				hits[h] = hits.get(h, 0) + r.hits[h]
		print("BOT %-7s won %d of %d   %.0f s a fight   %.0f%% health left   broke %s" % [w, won, n, secs / n, 100.0 * hp / n, broke])
		print("    boar tried: ", swings)
		print("    hits: ", hits)
	quit()
