extends Control
const R = preload("Roster.gd")
const RU := ["Рогач", "Стрекоза", "Паучок", "Большой Скат"]
const EN := ["Stag", "Dragonfly", "Spinner", "Great Ray"]
const ZH := ["锹甲", "蜻蜓", "小蜘蛛", "巨鳐"]
var actor
var fill := 1.0
var label := ""
var portrait: Texture2D
func attach(bot) -> void:
	actor = bot
	portrait = bot.visual.texture
	var lang := LocaleManager.locale
	var titles := RU if lang.begins_with("ru") else (ZH if lang.begins_with("zh") else EN)
	label = titles[bot.kind-R.STAG]
	mouse_filter = MOUSE_FILTER_IGNORE
	position = Vector2(709,983)
	size = Vector2(502,62)
	fill=bot.runtime_stats.health/bot.runtime_stats.max_health
	var title := HUDFactory.make_label(label,24,BroodUI.PAPER,4)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.size=Vector2(440,32)
	title.position=Vector2(42,-2)
	add_child(title)

func _process(dt: float) -> void:
	if not is_instance_valid(actor) or actor._is_dying:
		queue_free()
		return
	fill=lerpf(fill,actor.runtime_stats.health/actor.runtime_stats.max_health,1.-exp(-dt*5.))
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(actor): return
	var hp: float = actor.runtime_stats.health
	var maximum: float = actor.runtime_stats.max_health
	var edge := Color("75e8eb") if actor.runtime_stats.guarding>0. else BroodUI.INK
	draw_style_box(BroodUI.box(Color("301d32"),edge,26,3,4),Rect2(0,0,502,65))
	draw_style_box(BroodUI.box(Color("503348"),BroodUI.INK,14,2),Rect2(49,30,439,28))
	for part in [[fill,"ffcf99"],[hp/maximum,"dc5269"]]:
		draw_style_box(BroodUI.box(Color(part[1]),Color.TRANSPARENT,10,0),Rect2(53,34,maxf(1.,431.*part[0]),20))
	BroodUI.stamp(self,portrait,Rect2(-34,-12,91,91))
	BroodUI.text(self,Rect2(55,29,428,29),"%d / %d"%[ceil(hp),maximum],20)
