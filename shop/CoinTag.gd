extends Control
const COIN = preload("res://art/shop/coin.png")
var amount := 0:
	set(n):
		amount = n
		queue_redraw()
var wallet := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	wallet = get_parent().name == "Wallet"
	if wallet:
		RunSession.coins_changed.connect(_sync)
		_sync(RunSession.coins)
	RunSession.coins_changed.connect(func(_n): queue_redraw())
	resized.connect(queue_redraw)

func _sync(n: int) -> void:
	amount=n

func _draw() -> void:
	if size.y<1: return
	var units := 40.0 if wallet else 26.0
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*size.y/units)
	var w := units*size.x/size.y
	var d := 28.0 if wallet else 18.0
	var gap := 8.0 if wallet else 4.0
	var s := str(amount)
	var fs := 24 if wallet else 17
	while fs>10 and BroodUI.FONT.get_string_size(s,0,-1,fs).x>w-d-gap-9: fs-=1
	var field := maxf(13,BroodUI.FONT.get_string_size(s,0,-1,fs).x+2)
	var x := (w-d-gap-field)*0.5
	var cy := units*0.467
	BroodUI.stamp(self,COIN,Rect2(x,cy-d*0.5,d,d),1.2)
	BroodUI.text(self,Rect2(x+d+gap,cy-units/2,w-2*x-d-gap,units),s,fs,Color("ffdd89") if wallet else (BroodUI.PAPER if amount<=RunSession.coins else Color("ff867a")))
