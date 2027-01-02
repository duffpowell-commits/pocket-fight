extends Node
## Every number of the boar fight, in one place, each with a slider: DEV MENU -> TUNE -> brawl tuning.
## Seconds, metres, hit points. The rules (brawl_rules.gd) and the fight (brawl_sim.gd) read these live.
## A move is <who>_<move>_<number>: tell = the wind-up you can see, live = how long it can hit,
## rest = how long it leaves you open, dmg = hit points, part = what it takes off the part it lands on.

const TUNE := {
	"pet_hp": [20.0, 200.0], "pet_part_hp": [5.0, 60.0], "pet_speed": [1.0, 7.0], "pet_turn": [2.0, 20.0],
	"boar_hp": [40.0, 400.0], "boar_part_hp": [8.0, 100.0], "boar_speed": [0.5, 4.0], "boar_turn": [0.5, 6.0], "boar_size": [0.7, 2.0],
	"pet_bite_tell": [0.02, 0.5], "pet_bite_live": [0.03, 0.4], "pet_bite_rest": [0.05, 0.8], "pet_bite_dmg": [1.0, 20.0], "pet_bite_part": [0.0, 30.0], "pet_bite_reach": [0.0, 2.0],
	"pet_pounce_tell": [0.02, 0.8], "pet_pounce_live": [0.1, 0.8], "pet_pounce_rest": [0.05, 1.0], "pet_pounce_dmg": [1.0, 40.0], "pet_pounce_part": [0.0, 60.0], "pet_pounce_reach": [0.5, 6.0], "pet_pounce_wait": [0.0, 6.0], "pet_pounce_high": [0.1, 2.0],
	"pet_strike_tell": [0.02, 0.8], "pet_strike_live": [0.03, 0.5], "pet_strike_rest": [0.05, 1.0], "pet_strike_dmg": [1.0, 40.0], "pet_strike_part": [0.0, 60.0], "pet_strike_back": [0.0, 0.8], "pet_strike_reach": [0.0, 3.0], "pet_strike_wait": [0.0, 6.0],
	"pet_dive_tell": [0.1, 1.2], "pet_dive_live": [0.08, 0.6], "pet_dive_rest": [0.05, 1.2], "pet_dive_dmg": [1.0, 40.0], "pet_dive_part": [0.0, 60.0], "pet_dive_reach": [0.5, 6.0], "pet_dive_wait": [0.0, 8.0], "pet_dive_high": [0.5, 4.0],
	"dodge_time": [0.1, 1.0], "dodge_safe": [0.05, 0.9], "dodge_far": [0.5, 5.0], "dodge_wait": [0.0, 2.0], "close_call": [0.0, 0.5], "close_call_slow": [0.0, 1.0],
	"boar_shove_tell": [0.1, 1.5], "boar_shove_live": [0.05, 0.6], "boar_shove_rest": [0.1, 2.0], "boar_shove_dmg": [1.0, 40.0], "boar_shove_part": [0.0, 40.0], "boar_shove_reach": [0.0, 2.0],
	"boar_hook_tell": [0.1, 1.5], "boar_hook_live": [0.05, 0.6], "boar_hook_rest": [0.1, 2.0], "boar_hook_dmg": [1.0, 40.0], "boar_hook_part": [0.0, 40.0], "boar_hook_reach": [0.0, 2.0],
	"boar_charge_tell": [0.2, 2.0], "boar_charge_live": [0.3, 2.0], "boar_charge_rest": [0.1, 3.0], "boar_charge_dmg": [1.0, 40.0], "boar_charge_part": [0.0, 40.0], "boar_charge_reach": [2.0, 14.0], "boar_back_up": [0.0, 4.0], "charge_under": [0.0, 0.6], "charge_under_back": [0.2, 4.0],
	"boar_fling_tell": [0.2, 2.0], "boar_fling_live": [0.1, 1.0], "boar_fling_rest": [0.1, 2.0], "boar_fling_dmg": [1.0, 40.0], "boar_fling_part": [0.0, 40.0], "boar_fling_reach": [1.0, 8.0],
	"boar_pause": [0.0, 3.0], "boar_temper": [0.0, 1.0], "boar_angry_at": [0.0, 1.0], "boar_angry_speed": [1.0, 2.0],
	"hurt_time": [0.05, 1.0], "break_stun": [0.2, 4.0], "break_dmg": [0.0, 80.0], "shove_back": [0.0, 4.0],
	"spring_off": [0.0, 2.5],
	"toss_time": [0.3, 1.5], "toss_high": [0.0, 2.0], "bowl_time": [0.3, 1.5], "bowl_high": [0.0, 1.0], "knock_far": [0.0, 6.0], "bite_hold": [0.0, 0.4],
	"freeze_hit": [0.0, 0.3], "freeze_break": [0.0, 0.6], "buffer": [0.0, 0.6], "ground": [4.0, 20.0],
	"bat_hp": [72.0, 270.0], "bat_part_hp": [10.0, 80.0], "bat_size": [0.65, 1.0], "bat_turn": [1.0, 6.0], "bat_dive_bonus": [0.0, 4.0],
	"bat_swoop_tell": [0.3, 1.5], "bat_swoop_live": [0.1, 0.9], "bat_swoop_rest": [0.2, 1.5], "bat_swoop_reach": [2.0, 6.0], "bat_swoop_dmg": [1.0, 24.0], "bat_swoop_part": [0.0, 16.0],
	"bat_shove_tell": [0.3, 1.5], "bat_shove_live": [0.1, 0.9], "bat_shove_rest": [0.2, 1.5], "bat_shove_reach": [0.3, 1.8], "bat_shove_dmg": [1.0, 24.0], "bat_shove_part": [0.0, 16.0],
	"otter_hp": [72.0, 270.0], "otter_part_hp": [10.0, 80.0], "otter_size": [0.65, 1.0], "otter_turn": [1.0, 6.0], "otter_strike_bonus": [0.0, 4.0],
	"otter_charge_tell": [0.3, 1.5], "otter_charge_live": [0.1, 0.9], "otter_charge_rest": [0.2, 1.5], "otter_charge_reach": [2.0, 6.0], "otter_charge_dmg": [1.0, 24.0], "otter_charge_part": [0.0, 16.0],
	"otter_splash_tell": [0.3, 1.5], "otter_splash_live": [0.1, 0.9], "otter_splash_rest": [0.2, 1.5], "otter_splash_reach": [2.0, 6.0], "otter_splash_dmg": [1.0, 24.0], "otter_splash_part": [0.0, 16.0],
	"otter_strike_tell": [0.3, 1.5], "otter_strike_live": [0.1, 0.9], "otter_strike_rest": [0.2, 1.5], "otter_strike_reach": [0.3, 1.8], "otter_strike_dmg": [1.0, 24.0], "otter_strike_part": [0.0, 16.0],
	"otter_shove_tell": [0.3, 1.5], "otter_shove_live": [0.1, 0.9], "otter_shove_rest": [0.2, 1.5], "otter_shove_reach": [0.3, 1.8], "otter_shove_dmg": [1.0, 24.0], "otter_shove_part": [0.0, 16.0],
	"boar_pounce_bonus": [0.0, 5.0], "moss_bite_bonus": [0.0, 2.0],
	"forest_edge": [15.0, 40.0], "roam_run": [1.0, 2.0], "creep_at": [0.1, 0.95], "see_far": [3.0, 18.0], "see_asleep": [0.3, 4.0], "hear_near": [0.5, 6.0],
	"notice_secs": [0.2, 4.0], "lose_far": [6.0, 25.0], "lose_secs": [1.0, 12.0], "ambush_dmg": [0.0, 60.0], "ambush_stun": [0.0, 3.0], "crash_stun": [0.0, 4.0],
	"wet_heavy": [0.2, 1.0], "wet_light": [0.3, 1.0], "day_minutes": [1.0, 30.0], "boar_stroll": [0.2, 2.0],
	"moss_hp": [60.0, 900.0], "moss_part_hp": [10.0, 160.0], "moss_speed": [0.3, 4.0], "moss_turn": [0.5, 6.0], "moss_pause": [0.0, 3.0], "moss_leash": [4.0, 14.0],
	"moss_shove_tell": [0.1, 1.5], "moss_shove_live": [0.05, 0.6], "moss_shove_rest": [0.1, 2.0], "moss_shove_dmg": [1.0, 40.0], "moss_shove_part": [0.0, 40.0], "moss_shove_reach": [0.0, 2.0],
	"moss_gore_tell": [0.2, 2.0], "moss_gore_live": [0.05, 0.8], "moss_gore_rest": [0.1, 2.5], "moss_gore_dmg": [1.0, 40.0], "moss_gore_part": [0.0, 40.0], "moss_gore_reach": [0.0, 3.0],
	"moss_slam_tell": [0.3, 2.5], "moss_slam_live": [0.1, 1.0], "moss_slam_rest": [0.1, 3.0], "moss_slam_dmg": [1.0, 40.0], "moss_slam_part": [0.0, 40.0], "moss_slam_reach": [0.0, 3.0], "moss_slam_wide": [1.5, 6.0],
	"moss_bellow_tell": [0.3, 2.5], "moss_bellow_live": [0.1, 1.5], "moss_bellow_rest": [0.1, 3.0], "moss_bellow_dmg": [1.0, 40.0], "moss_bellow_part": [0.0, 40.0], "moss_bellow_reach": [2.0, 10.0],
	"moss_size": [1.0, 2.6], "moss_round": [2.2, 5.0], "moss_walk": [0.3, 3.0], "moss_push": [1.5, 8.0], "moss_sit": [4.0, 60.0], "moss_roar": [0.8, 4.0],
	"moss_see": [3.0, 16.0], "moss_hear": [1.0, 8.0], "moss_notice_secs": [0.2, 4.0], "moss_watch": [6.0, 16.0], "moss_far": [8.0, 24.0], "moss_lose_secs": [1.0, 12.0],
}

var pet_hp := 72.0
var pet_part_hp := 20.0
var pet_speed := 3.6
var pet_turn := 9.0
var boar_hp := 270.0
var boar_part_hp := 44.0
var boar_speed := 1.5
var boar_turn := 1.9
var boar_size := 1.28

var pet_bite_tell := 0.09
var pet_bite_live := 0.10
var pet_bite_rest := 0.22
var pet_bite_dmg := 2.6
var pet_bite_part := 2.0
var pet_bite_reach := 0.7
var pet_pounce_tell := 0.17
var pet_pounce_live := 0.36
var pet_pounce_rest := 0.30
var pet_pounce_dmg := 8.0
var pet_pounce_part := 11.0
var pet_pounce_reach := 3.4
var pet_pounce_wait := 1.7
var pet_pounce_high := 0.62
var pet_strike_tell := 0.26
var pet_strike_live := 0.13
var pet_strike_rest := 0.28
var pet_strike_dmg := 7.0
var pet_strike_part := 12.0
var pet_strike_reach := 0.6
var pet_strike_back := 0.25       # a strike is all neck: how far the body stays back from it
var pet_strike_wait := 2.0
var pet_dive_tell := 0.52
var pet_dive_live := 0.20
var pet_dive_rest := 0.42
var pet_dive_dmg := 11.0
var pet_dive_part := 14.0
var pet_dive_reach := 3.6
var pet_dive_wait := 3.4
var pet_dive_high := 1.45

var dodge_time := 0.36
var dodge_safe := 0.27
var dodge_far := 2.3
var dodge_wait := 0.35
var close_call := 0.20           # a dodge started this late before the blow is a close call...
var close_call_slow := 0.35      # ...and time slows for this long

var boar_shove_tell := 0.40
var boar_shove_live := 0.16
var boar_shove_rest := 0.55
var boar_shove_dmg := 9.0
var boar_shove_part := 5.0
var boar_shove_reach := 0.7
var boar_hook_tell := 0.62
var boar_hook_live := 0.20
var boar_hook_rest := 0.75
var boar_hook_dmg := 13.0
var boar_hook_part := 9.0
var boar_hook_reach := 0.55
var boar_charge_tell := 0.95
var boar_charge_live := 0.95
var boar_charge_rest := 1.15
var boar_charge_dmg := 17.0
var boar_charge_part := 11.0
var boar_charge_reach := 7.5
var boar_back_up := 1.6          # how far it backs off before it charges
var charge_under := 0.30         # in a charge its lowered head gets this far under yours, metres: heads only, bodies never...
var charge_under_back := 0.90    # ...and backs out again this fast, metres a second
var boar_fling_tell := 0.80
var boar_fling_live := 0.35
var boar_fling_rest := 0.70
var boar_fling_dmg := 8.0
var boar_fling_part := 8.0
var boar_fling_reach := 4.6

var boar_pause := 0.62           # a breath between two of its moves
var boar_temper := 0.30          # every hit it takes while it waits shortens the wait by this
var boar_angry_at := 0.35        # under this share of its health it hurries
var boar_angry_speed := 1.22
var hurt_time := 0.26
var break_dmg := 26.0            # breaking a part of the boar costs it this much health on top
var break_stun := 1.5            # a broken part drops its owner for this long
var shove_back := 1.1
var toss_time := 0.72            # HOOK throws your pet: this long in the air...
var toss_high := 0.95            # ...this high
var bowl_time := 0.68            # CHARGE bowls it over: this long to roll and get up...
var bowl_high := 0.22            # ...leaving the ground by this much
var knock_far := 2.6             # and either way it lands this far off. Nothing can hit it until it's up
var bite_hold := 0.17            # a bite that lands hangs on this long, shaking
var spring_off := 0.95           # after a pounce or a dive lands, the pet hops back this far
var freeze_hit := 0.055
var freeze_break := 0.16
var buffer := 0.22               # a tap this early still counts
var ground := 9.0                # how far from the middle anyone can go


func _ready() -> void:
	name = "Numbers"
	add_to_group("tunable")
	var dm := get_node_or_null("/root/DebugMenu")
	if dm != null:
		dm.apply_tune(self)


## n("pet", "bite", "dmg") -> pet_bite_dmg. A number a move doesn't have is 0.
func n(who: String, move: String, what: String) -> float:
	var v: Variant = get("%s_%s_%s" % [who, move, what])
	return v if v != null else 0.0

# The Forest (forest_sim.gd).
var boar_pounce_bonus := 2.0
var moss_bite_bonus := 0.5

# The night flier. Its one special move has the same warning even when hurt.
var bat_dive_bonus := 2.0
var bat_size := 0.72
var bat_hp := 96.0
var bat_part_hp := 20.0
var bat_turn := 4.0
var bat_swoop_tell := 1.2
var bat_swoop_live := 0.55
var bat_swoop_rest := 1.4
var bat_swoop_reach := 4.2
var bat_swoop_dmg := 10.0
var bat_swoop_part := 7.0
var bat_shove_tell := 0.55
var bat_shove_live := 0.2
var bat_shove_rest := 0.55
var bat_shove_reach := 1.0
var bat_shove_dmg := 5.0
var bat_shove_part := 3.0


# River encounter only. The otter uses the existing swim model at its original scale.
var otter_strike_bonus := 1.5
var otter_size := 0.80
var otter_hp := 136.0
var otter_part_hp := 26.0
var otter_turn := 3.6
var otter_charge_tell := 0.76
var otter_charge_live := 0.52
var otter_charge_rest := 0.85
var otter_charge_reach := 4.0
var otter_charge_dmg := 11.0
var otter_charge_part := 8.0
var otter_splash_tell := 0.74
var otter_splash_live := 0.25
var otter_splash_rest := 0.60
var otter_splash_reach := 4.2
var otter_splash_dmg := 7.0
var otter_splash_part := 6.0
var otter_strike_tell := 0.48
var otter_strike_live := 0.18
var otter_strike_rest := 0.52
var otter_strike_reach := 1.1
var otter_strike_dmg := 8.0
var otter_strike_part := 7.0
var otter_shove_tell := 0.44
var otter_shove_live := 0.18
var otter_shove_rest := 0.54
var otter_shove_reach := 1.0
var otter_shove_dmg := 5.0
var otter_shove_part := 3.0

var forest_edge := 27.0          # how far from the middle anyone can go
var roam_run := 1.45             # out of a fight you run this much faster
var creep_at := 0.62             # push the stick less than this and you creep: tall grass hides a creeping pet
var see_far := 9.5               # the boar sees you this far ahead of it...
var see_asleep := 1.3            # ...and feels you this close when it sleeps
var hear_near := 2.6             # and hears you this close, whichever way it looks, unless you creep
var notice_secs := 1.1           # how long it needs to be sure, at arm's length; twice that far off
var lose_far := 13.0             # get this far away, or hide in the grass...
var lose_secs := 4.5             # ...for this long, and it gives up
var ambush_dmg := 26.0           # a first blow it never saw coming does this much more
var ambush_stun := 1.3
var crash_stun := 1.9            # a charge that ends in a tree
var wet_heavy := 0.45            # the stream slows the boar to this
var wet_light := 0.80            # and your pet to this
var day_minutes := 8.0           # one day and one night
var boar_stroll := 0.75
# Old Moss, by his treehouse. Slower than the boar and hits harder: every blow can be seen coming from far off.
var moss_hp := 320.0
var moss_part_hp := 52.0
var moss_speed := 1.35
var moss_turn := 1.55
var moss_pause := 0.85
var moss_leash := 8.5            # he won't go further than this from his tree, whatever you do
var moss_shove_tell := 0.55
var moss_shove_live := 0.18
var moss_shove_rest := 0.60
var moss_shove_dmg := 6.0
var moss_shove_part := 5.0
var moss_shove_reach := 0.8
var moss_gore_tell := 0.85
var moss_gore_live := 0.26
var moss_gore_rest := 0.95
var moss_gore_dmg := 14.0
var moss_gore_part := 9.0
var moss_gore_reach := 0.9
var moss_slam_tell := 1.05
var moss_slam_live := 0.17
var moss_slam_rest := 1.25
var moss_slam_dmg := 16.0
var moss_slam_part := 11.0
var moss_slam_reach := 0.7
var moss_slam_wide := 3.1
var moss_bellow_tell := 1.00
var moss_bellow_live := 0.55
var moss_bellow_rest := 0.95
var moss_bellow_dmg := 8.0
var moss_bellow_part := 7.0
var moss_bellow_reach := 5.4
var moss_size := 1.75
var moss_round := 3.3            # how wide a circle he walks
var moss_walk := 1.05
var moss_push := 3.2             # seconds he takes to get the ladder up, once he has it in both paws
var moss_sit := 15.0             # and how long he sits under it
var moss_roar := 2.4
var moss_see := 8.5              # he sees you this far ahead of him, unless you're in the tall grass...
var moss_hear := 3.6             # ...and hears you this close, unless you creep
var moss_notice_secs := 0.8
var moss_watch := 11.0           # in the grass this close, you can see what he does
var moss_far := 13.0             # this far from the tree...
var moss_lose_secs := 4.0        # ...for this long, and he leaves it at that
