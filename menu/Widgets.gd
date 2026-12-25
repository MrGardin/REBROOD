extends Button
## Shared relief and pictograms for title, pause and preferences.
const UI = preload("res://scripts/BroodUI.gd")
const GREEN := Color("297468")
const COPPER := Color("96563c")
const BERRY := Color("8c4049")
const OCEAN := Color("285176")
const WALNUT := Color("694430")
var face := GREEN
var symbol := ""
var caption := ""
var px := 24
var lift := 0.0

static func relief(c: CanvasItem, r: Rect2, body: Color, edge: Color, radius: int, depth: int) -> void:
	var base := r
	base.position.y += depth
	c.draw_style_box(UI.box(body.darkened(.55),UI.INK,radius,3,4),base)
	c.draw_style_box(UI.box(body.darkened(.28),UI.INK,radius,3),r)
	c.draw_style_box(UI.box(body,edge,radius-3,2),r.grow(-3))
	var cap := r.grow(-6)
	cap.size.y = roundf(cap.size.y*.44)
	c.draw_style_box(UI.box(Color(1,.84,.58,.062),Color.TRANSPARENT,radius-6,0),cap)

static func make(host: Control, area: Rect2, key: String, color: Color, fs: int, icon_id: String, action: Callable) -> Button:
	var b := new()
	b.name = key
	b.face = color
	b.px = fs
	b.symbol = icon_id
	b.position = area.position
	b.size = area.size
	b.pivot_offset = b.size*.5
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	host.add_child(b)
	b.mouse_entered.connect(b._over)
	b.pressed.connect(Foley.cue.bind("drop"))
	b.pressed.connect(action)
	return b

func _over() -> void:
	Foley.cue("hover")
	grab_focus()

func _process(dt: float) -> void:
	var v := move_toward(lift,1.0 if has_focus() or is_hovered() else 0.0,dt*9)
	if v != lift:
		lift = v
		queue_redraw()

func _draw() -> void:
	var y := 4.0 if button_pressed else -lift*2.0
	var box := Rect2(Vector2(0,y),size)
	var rim := Color("e6b57f").lerp(Color("fff3b5"),lift)
	relief(self,box,face.lightened(lift*.12),rim,13,1 if button_pressed else 6)
	var w := roundf(px*1.05)
	var slot := 0.0 if symbol=="" or caption=="" else w+px*.51
	var fs := px
	var avail := size.x-slot-26
	while fs>11 and UI.FONT.get_string_size(caption,0,-1,fs).x>avail: fs-=1
	var width := UI.FONT.get_string_size(caption,0,-1,fs).x
	if symbol:
		var mid := box.get_center()-Vector2((width+slot-w)*.5 if caption else 0.0,0)
		_icon(mid+Vector2(0,2.5),w,UI.INK)
		_icon(mid,w,Color("ffeaac") if symbol!="steam" else Color.WHITE)
	if caption:
		var p := box.get_center()+Vector2((slot-width)*.5,(UI.FONT.get_ascent(fs)-UI.FONT.get_descent(fs))*.5+fs*.055)
		draw_string_outline(UI.FONT,p.round()+Vector2(0,2),caption,0,-1,fs,4,UI.INK)
		draw_string(UI.FONT,p.round(),caption,0,-1,fs,UI.PAPER)

func _icon(c: Vector2, w: float, col: Color) -> void:
	var r := .45*w
	match symbol:
		"ascending","descending":
			for i in 3:
				var y:=c.y+(i-1)*r*.76
				var span:=float(i if symbol=="ascending" else 2-i)
				draw_line(Vector2(c.x-r,y),Vector2(c.x+r*(.03+.5*span),y),col,r*.4,true)
		"book":
			for side in [-1,1]:
				var d := Vector2(side*r,0)
				var h := Vector2.DOWN*r
				draw_colored_polygon([c+.07*d-.60*h,c+.48*d-.79*h,c+d-.73*h,c+d+.57*h,c+.52*d+.51*h,c+.07*d+.73*h],col)
				draw_polyline([c+1.16*d-.51*h,c+1.16*d+.78*h,c+.5*d+.72*h,c+.08*d+.93*h],col,r*.11,true)
				if col!=UI.INK:
					for j in 3:
						draw_line(c+.25*d+(.26*j-.38)*h,c+.8*d+(.26*j-.46)*h,face,r*.083,true)
		"steam":
			draw_texture_rect(preload("res://art/menu/steam.svg"),Rect2(c-Vector2.ONE*w*.5,Vector2.ONE*w),false,col)
		"play":
			draw_colored_polygon([c+Vector2(-.68,-1)*r,c+Vector2(1,0)*r,c+Vector2(-.68,1)*r],col)
		"settings":
			for i in 8:
				var d := Vector2.RIGHT.rotated(i*TAU/8.0)*r
				draw_line(c+.58*d,c+d,col,r*.37,true)
			draw_arc(c,r*.55,0,TAU,32,col,r*.46,true)
		"quit":
			draw_arc(c+Vector2.DOWN*r*.09,r*.8,-.9,PI+.9,32,col,r*.25,true)
			draw_line(c-Vector2.DOWN*r,c,col,r*.24,true)
		"left","right","back":
			var d := Vector2.LEFT if symbol!="right" else Vector2.RIGHT
			draw_polyline([c-(d*.4+Vector2.UP*.64)*r,c+d*.4*r,c-(d*.4+Vector2.DOWN*.64)*r],col,r*.29,true)

func _make_custom_tooltip(for_text: String) -> Object:
	var label := Label.new()
	UI.style(label,20)
	label.text = for_text
	label.add_theme_stylebox_override("normal",UI.box(WALNUT,UI.RIM,9,2))
	return label

# A button draws its relief after the draw signal. Children are painted last.
static func label_on(host: Control, key: String, rect: Rect2, words: String, fs: int, tint := UI.PAPER) -> Label:
	var line := Label.new()
	line.name=key
	line.mouse_filter=MOUSE_FILTER_IGNORE
	line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	while fs>12 and UI.FONT.get_string_size(words,0,-1,fs).x>rect.size.x-6: fs-=1
	UI.style(line,fs,tint)
	line.text=words
	line.position=rect.position
	line.size=rect.size
	host.add_child(line)
	return line

static func picture_on(host: Control, key: String, rect: Rect2, tex: Texture2D) -> TextureRect:
	var image:=TextureRect.new()
	image.name=key
	image.texture=tex
	image.mouse_filter=MOUSE_FILTER_IGNORE
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.position=rect.position
	image.size=rect.size
	host.add_child(image)
	return image
