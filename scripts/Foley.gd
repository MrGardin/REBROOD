extends Node
## All sounds are short edited foley. Effects have their own pool so a crowd
## cannot steal a purchase confirmation. Variation is independent of combat RNG.
const CUES := {
	"bite":[-13,200,"res://audio/felt/bite.wav"],
	"leaf":[-11,380,"res://audio/felt/leaf.wav"],
	"alarm":[-13,800,"res://audio/felt/alarm.wav"],
	"bot_purr": [-20, 1100, "res://audio/parade/purr.wav"],
	"bot_twins": [-19, 480, "res://audio/parade/twins.wav"],
	"bot_hoot": [-14, 1400, "res://audio/parade/hoot.wav"],
	"bot_bounce": [-17, 380, "res://audio/parade/bounce.wav"],
	"bot_puff": [-19, 290, "res://audio/parade/puff.wav"],
	"bot_hiccup": [-19, 430, "res://audio/parade/hiccup.wav"],
	"bot_nurse": [-21, 950, "res://audio/parade/nurse.wav"],
	"bot_bubble": [-19, 240, "res://audio/parade/bubble.wav"],
	"bot_whoosh": [-18, 250, "res://audio/parade/whoosh.wav"],
	"bot_spring": [-18, 400, "res://audio/parade/spring.wav"],
	"bot_hello": [-20, 710, "res://audio/parade/hello.wav"],
	"pup_sigh": [-12, 200, "res://audio/felt/pup_sigh.wav"],
	"pup_chirp": [-12, 200, "res://audio/felt/pup_chirp.wav"],
	"pup_laugh": [-12, 200, "res://audio/felt/pup_laugh.wav"],
	"pup_trill": [-12, 200, "res://audio/felt/pup_trill.wav"],
	"hover": [-17, 66, "res://audio/felt/hover.wav"],
	"lift": [-14, 65, "res://audio/felt/lift.wav"],
	"buy": [-11, 90, "res://audio/felt/buy.wav"],
	"drop": [-12, 80, "res://audio/felt/drop.wav"],
	"insert": [-10, 80, "res://audio/felt/insert.wav"],
	"link": [-15, 150, "res://audio/felt/link.wav"],
	"unlock": [-11, 230, "res://audio/felt/unlock.wav"],
	"return": [-16, 80, "res://audio/felt/return.wav"],
	"deal": [-12, 100, "res://audio/felt/deal.wav"],
	"open": [-15, 270, "res://audio/felt/open.wav"],
	"close": [-16, 270, "res://audio/felt/close.wav"],
	"gain": [-13, 115, "res://audio/felt/gain.wav"],
	"feed": [-14, 115, "res://audio/felt/feed.wav"],
	"double": [-13, 110, "res://audio/felt/double.wav"],
	"collect": [-14, 65, "res://audio/felt/collect.wav"],
	"tick": [-24, 650, "res://audio/felt/tick.wav"],
	"coin": [-16, 145, "res://audio/felt/coin.wav"],
	"wave": [-17, 360, "res://audio/felt/wave.wav"],
	"hit": [-17, 103, "res://audio/felt/hit.wav"],
	"hurt": [-12, 180, "res://audio/felt/hurt.wav"],
	"heal": [-24, 1250, "res://audio/felt/heal.wav"],
	"mine": [-23, 215, "res://audio/felt/mine.wav"],
	"arc": [-22, 215, "res://audio/felt/arc.wav"],
	"spit": [-21, 210, "res://audio/felt/spit.wav"],
	"well": [-23, 440, "res://audio/felt/well.wav"],
	"dash": [-21, 240, "res://audio/felt/dash.wav"],
	"spark": [-17, 170, "res://audio/felt/spark.wav"],
	"web": [-20, 330, "res://audio/felt/web.wav"],
	"curse": [-21, 320, "res://audio/felt/curse.wav"],
	"nectar": [-23, 385, "res://audio/felt/nectar.wav"],
	"fire": [-23, 375, "res://audio/felt/fire.wav"],
	"slime": [-22, 350, "res://audio/felt/slime.wav"],
	"fall": [-21, 170, "res://audio/felt/fall.wav"],
	"jump": [-24, 180, "res://audio/felt/jump.wav"],
	"hatch": [-18, 130, "res://audio/felt/hatch.wav"],
	"land": [-23, 180, "res://audio/felt/land.wav"],
}
var bank := {}
var voices: Array[AudioStreamPlayer] = []
var next_at := {}
var rng := RandomNumberGenerator.new()
var sequence_end := 0
var stage := 0
const UI := ["bite","leaf","alarm","pup_sigh","pup_chirp","pup_laugh","pup_trill","hover","lift","buy","drop","insert","link","unlock","return","deal","open","close","gain","feed","double","collect","coin"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	for key in CUES: bank[key]=load(CUES[key][2])
	for i in 14:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		voices.append(player)

func cue(key: String) -> void:
	var now := Time.get_ticks_msec()
	if now < next_at.get(key,0): return
	var config: Array = CUES[key]
	var ui := key in UI
	var pitch := rng.randf_range(.964,1.036)
	if key in ["double","feed","collect","gain","link"]:
		stage = mini(5,stage+1) if now < sequence_end else 0
		sequence_end = now+850
		pitch *= 1.0+.053*stage
	elif key in ["buy","deal","close"]: sequence_end=0
	var free: AudioStreamPlayer
	var busy := 0
	for i in range(0 if ui else 6,6 if ui else voices.size()):
		if voices[i].playing: busy+=1
		elif not free: free=voices[i]
	if not free: return
	next_at[key] = now+config[1]
	free.stream = bank[key]
	free.pitch_scale = pitch
	free.volume_db = config[0]-minf(7.0,busy*(.65 if ui else 1.5))
	free.play()
