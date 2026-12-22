extends Control
const COIN = preload("res://art/shop/coin.svg")
const FACE = preload("res://AminahsSchoolbookSansSerif-Bold.ttf")
var amount := -1
var wallet := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	wallet = get_parent().name == "Wallet"
	if wallet: RunSession.coins_changed.connect(_sync)
	_sync()

func _sync(_n := 0) -> void:
	amount = RunSession.coins if wallet else get_parent().text.to_int()
	queue_redraw()

func _process(_dt: float) -> void:
	if not wallet and amount != get_parent().text.to_int(): _sync()

func _draw() -> void:
	var s := str(amount)
	var k := size.y / (50.0 if wallet else 26.0)
	var d := (37 if wallet else 19)*k
	var fs := maxi(8,roundi((28 if wallet else 17)*k))
	while fs>8 and FACE.get_string_size(s,0,-1,fs).x+d+10*k>size.x: fs -= 1
	var w := FACE.get_string_size(s,0,-1,fs).x
	var x := 11*k if wallet else (size.x-w-d-3*k)*0.5
	var y := size.y*0.47 - (0.0 if wallet else 2.0)
	draw_texture_rect(COIN,Rect2(x,y-d*0.5,d,d),false)
	var p := Vector2((size.x-w)*0.55 if wallet else x+d+3*k,y+(FACE.get_ascent(fs)-FACE.get_descent(fs))*0.5)
	draw_string_outline(FACE,p,s,0,-1,fs,3,Color("291410"))
	draw_string(FACE,p,s,0,-1,fs,Color("ffdf88") if wallet else Color.WHITE)
