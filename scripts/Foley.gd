extends Node
## Short, non-looping sounds. Busy swarms share a small pool and a per-event cooldown.
var bank := {
	"tap": "res://audio/ui/tap.wav", "flip": "res://audio/ui/flip.wav",
	"snap": "res://audio/ui/snap.wav", "clink": "res://audio/ui/clink.wav",
	"latch": "res://audio/ui/latch.wav", "air": "res://audio/ui/air.wav",
	"pearl": "res://audio/ui/pearl.wav", "thump": "res://audio/ui/thump.wav",
	"pulse": "res://audio/ui/pulse.wav"
}
# sample, pitch, volume dB, minimum distance between events in ms
const CUES := {
	"hover":["tap",1.28,-21,115], "lift":["flip",1.33,-23,65],
	"buy":["clink",1.15,-17,90], "drop":["latch",0.84,-19,90],
	"insert":["snap",1.25,-16,90], "link":["pearl",1.45,-22,150],
	"unlock":["latch",1.19,-14,230], "return":["tap",0.65,-16,70],
	"deal":["flip",0.85,-19,90], "open":["air",0.84,-22,260],
	"close":["air",1.25,-23,220], "gain":["pearl",1.07,-19,205],
	"feed":["pulse",1.28,-22,175], "double":["clink",1.5,-22,160],
	"tick":["tap",0.88,-26,600], "coin":["clink",1.39,-24,170],
	"wave":["thump",0.86,-23,490], "hit":["thump",1.31,-26,155],
	"hurt":["thump",0.72,-16,180], "heal":["pulse",1.2,-28,800],
	"mine":["tap",0.85,-29,270], "arc":["air",1.4,-28,260],
	"spit":["snap",1.61,-30,245], "well":["pulse",0.7,-25,430],
	"dash":["air",1.7,-26,240], "spark":["clink",1.88,-30,240],
	"web":["flip",0.72,-27,315], "curse":["pulse",0.84,-24,320],
	"nectar":["tap",1.55,-32,410], "fire":["air",1.8,-31,320],
	"slime":["snap",0.86,-30,380], "fall":["latch",0.67,-29,230],
	"idle":["air",0.65,-40,5000], "glint":["pearl",1.25,-39,7000]
}
var voices: Array[AudioStreamPlayer] = []
var next_at := {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	for key in bank: bank[key]=load(bank[key])
	for i in 12:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		voices.append(player)

func cue(key: String) -> void:
	var now := Time.get_ticks_msec()
	if now < next_at.get(key,0): return
	var config: Array = CUES[key]
	next_at[key] = now + config[3]
	for player in voices:
		if player.playing: continue
		player.stream = bank[config[0]]
		player.pitch_scale = config[1]*rng.randf_range(0.97,1.03)
		player.volume_db = config[2]
		player.play()
		return
