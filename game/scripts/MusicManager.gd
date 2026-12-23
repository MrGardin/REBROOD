extends Node
## Each location owns a playhead. Freeze inactive streams after the fade.
const SHOPS := ["market","bazaar","snacks"]
const RECORDS := {
	"market":preload("res://audio/score/market.ogg"),
	"bazaar":preload("res://audio/score/bazaar.ogg"),
	"snacks":preload("res://audio/score/snacks.ogg")
}
var next_shop := 0
const FADE := .88
const WAVES := ["field", "swarm", "rush"]
var current := ""
var players := {}
var gains := {}
var battle_index := 0
var duck := 1.0

var quitting := false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	RunSession.shop_opened.connect(func(_wave): _shop_track())
	RunSession.shop_closed.connect(func(_wave): switch(WAVES[battle_index]))

func _shop_track() -> void:
	switch(SHOPS[next_shop])
	next_shop = (next_shop+1)%SHOPS.size()

func start_battle() -> void:
	battle_index = 0
	next_shop = 0
	for key in WAVES + SHOPS:
		if players.has(key):
			players[key].stop()
			gains[key] = 0.0
	switch(WAVES[0])

func switch(key: String) -> void:
	if quitting: return
	if not players.has(key):
		var stream: AudioStreamOggVorbis = RECORDS[key] if key in SHOPS else load("res://audio/score/%s.ogg" % key) as AudioStreamOggVorbis
		if not stream: return
		stream.loop = key=="title"
		var voice := AudioStreamPlayer.new()
		voice.stream = stream
		voice.bus = &"Music"
		voice.volume_db = -80
		voice.finished.connect(_ended.bind(key))
		add_child(voice)
		players[key] = voice
		gains[key] = 0.0
	current = key
	var player: AudioStreamPlayer = players[key]
	player.stream_paused = false
	if not player.playing: player.play()

func _ended(key: String) -> void:
	if key != current: return
	if key in SHOPS:
		_shop_track()
		return
	if not key in WAVES: return
	battle_index = (battle_index+1) % WAVES.size()
	switch(WAVES[battle_index])

func _process(delta: float) -> void:
	if quitting: return
	# Overlap the tail with the next record, even if the shop stays open.
	if current in SHOPS:
		var record: AudioStreamPlayer = players[current]
		if record.playing and record.get_playback_position()>=record.stream.get_length()-FADE:
			_shop_track()
	duck = move_toward(duck,0.52 if get_tree().paused else 1.0,delta*2.6)
	for key in players:
		var voice: AudioStreamPlayer = players[key]
		var f := move_toward(float(gains[key]),1.0 if key==current else 0.0,delta/FADE)
		gains[key] = f
		voice.volume_db = linear_to_db(maxf(.0001,sin(f*PI*.5)*duck))
		if f==0 and voice.playing and not voice.stream_paused:
			if key in SHOPS and voice.get_playback_position()>=voice.stream.get_length()-FADE:
				voice.stop()
			else: voice.stream_paused=true

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: shutdown()

func shutdown(status := 0) -> void:
	if quitting: return
	quitting = true
	get_tree().paused = true
	# Let the mixer release Ogg playbacks before tearing down the audio server.
	for voice in players.values():
		voice.stream_paused = false
		voice.stop()
		voice.stream = null
	players.clear()
	for voice in Foley.voices:
		voice.stop()
		voice.stream = null
	var deadline := Time.get_ticks_msec()+260
	while Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	get_tree().quit(status)
