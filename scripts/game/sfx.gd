## Sound effects: a small pool of players fed by the procedurally generated WAVs in assets/sfx.
## Regenerate the sounds with `python tools/sfx_gen.py`. Use from anywhere: GS.sfx("hit_slash").
class_name Sfx
extends Node

const DIR := "res://assets/sfx/"
const POOL := 16
## per-sound mix (dB) so the generated files, all normalised to the same peak, sit well together
const MIX := {
	"sword_swing": -10.0, "sword_fly": -11.0, "hit_slash": -6.0, "fist_swing": -10.0, "fist_hit": -6.0,
	"dash": -9.0, "burst": -2.0, "enemy_die": -7.0, "player_hurt": -5.0, "coin": -12.0,
	"breakthrough": -3.0, "wave_start": -6.0, "boss_drums": -1.0, "boss_roar": -1.0,
	"boss_charge_warn": -5.0, "boss_rush": -4.0, "rain_warn": -10.0, "rain_land": -7.0,
	"quake": -3.0, "enrage": -1.0, "boss_death": 0.0, "ui_click": -9.0, "ui_open": -10.0,
}

var streams := {}
var players: Array[AudioStreamPlayer] = []
var next := 0
var last_played := {}
var volume_db := -3.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# boss fights stack drums, roars and hits: a limiter on the master bus keeps them from clipping
	var has_limiter := false
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter:
			has_limiter = true
	if not has_limiter:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.5
		lim.pre_gain_db = 0.0
		AudioServer.add_bus_effect(0, lim)
	for n in MIX:
		var path: String = DIR + n + ".wav"
		if ResourceLoader.exists(path):
			streams[n] = load(path)
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)


## pitch_jitter: random +- pitch so repeated hits don't sound machine-gunned.
func play(n: String, vol := 0.0, pitch_jitter := 0.06, pitch := 1.0) -> void:
	if not streams.has(n):
		return
	var now := Time.get_ticks_msec()
	if now - int(last_played.get(n, -1000)) < 35:   # the same sound twice within 35 ms adds only mud
		return
	last_played[n] = now
	var p := players[next]
	next = (next + 1) % POOL
	p.stream = streams[n]
	p.volume_db = MIX.get(n, -6.0) + vol + volume_db
	p.pitch_scale = pitch * (1.0 + randf_range(-pitch_jitter, pitch_jitter))
	p.play()
