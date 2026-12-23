extends Node
## Each location owns a playhead. Freeze inactive streams after the fade.
const MARKET := preload("res://audio/score/market.ogg")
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
	RunSession.shop_opened.connect(func(_wave): switch("market"))
	RunSession.shop_closed.connect(func(_wave): switch(WAVES[battle_index]))

func start_battle() -> void:
	battle_index = 0
	for key in WAVES + ["market"]:
		if players.has(key):
			players[key].stop()
			gains[key] = 0.0
	switch(WAVES[0])

func switch(key: String) -> void:
	if quitting: return
	if not players.has(key):
		var stream: AudioStreamOggVorbis = MARKET if key=="market" else load("res://audio/score/%s.ogg" % key) as AudioStreamOggVorbis
		if not stream: return
		stream.loop = not key in WAVES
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
	if key != current or not key in WAVES: return
	battle_index = (battle_index+1) % WAVES.size()
	switch(WAVES[battle_index])

func _process(delta: float) -> void:
	duck = move_toward(duck,0.52 if get_tree().paused else 1.0,delta*2.6)
	for key in players:
		var voice: AudioStreamPlayer = players[key]
		var f := move_toward(float(gains[key]),1.0 if key==current else 0.0,delta/0.88)
		gains[key] = f
		voice.volume_db = linear_to_db(maxf(.0001,sin(f*PI*.5)*duck))
		if f==0 and voice.playing and not voice.stream_paused: voice.stream_paused=true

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
