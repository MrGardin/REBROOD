class_name BroodUI
extends RefCounted
const FONT = preload("res://AminahsSchoolbookSansSerif-Bold.ttf")
const INK = Color("241625")
const RIM = Color("edc281")
const PAPER = Color("fff0cf")
const CAST = Color("160d1dae")
const UP = Color("93efab")
const DOWN = Color("ff897e")
const ACCENTS = [Color("ff9d72"),Color("ffe18a"),Color("ff8e9e"),Color("93efab")]

static func num(n: float, places := 4) -> String:
	var s := String.num(n,places).trim_suffix(".0")
	return s.replace(".",",") if TranslationServer.get_locale().begins_with("ru") else s

static func signed_amount(n: float) -> String:
	return ("+" if n>0 else "") + num(n)

static func change(n: float) -> Color:
	return UP if n>0 else (DOWN if n<0 else PAPER)

static func style(node: Control, fs: int, color := PAPER) -> void:
	node.add_theme_font_override("font",FONT)
	node.add_theme_font_size_override("font_size",fs)
	node.add_theme_color_override("font_color",color)
	node.add_theme_color_override("font_outline_color",INK)
	node.add_theme_constant_override("outline_size",maxi(2,roundi(fs*0.135)))
	node.add_theme_color_override("font_shadow_color",CAST)
	node.add_theme_constant_override("shadow_offset_x",0)
	node.add_theme_constant_override("shadow_offset_y",maxi(2,roundi(fs*0.105)))

static func box(fill: Color, border: Color, radius: int, weight := 2, depth := 0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = border
	b.set_corner_radius_all(radius)
	b.set_border_width_all(weight)
	if depth>0:
		b.shadow_size = ceili(depth*0.65)
		b.shadow_color = CAST
		b.shadow_offset = Vector2(0,depth)
	return b

static func text(node: CanvasItem, rect: Rect2, s: String, fs: int, tint := PAPER) -> void:
	while fs>10 and FONT.get_string_size(s,0,-1,fs).x>rect.size.x: fs-=1
	var baseline := rect.get_center().y + fs*0.079 + (FONT.get_ascent(fs)-FONT.get_descent(fs))*0.5
	var p := Vector2(rect.position.x,baseline).round()
	node.draw_string(FONT,p+Vector2(0,2),s,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,fs,CAST)
	node.draw_string(FONT,p,s,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,fs,tint)

static func stamp(node: CanvasItem, tex: Texture2D, rect: Rect2, depth := 2.0, color := Color.WHITE) -> void:
	var cast := rect
	cast.position.y += depth
	node.draw_texture_rect(tex,cast,false,Color(CAST,CAST.a*color.a))
	node.draw_texture_rect(tex,rect,false,color)
