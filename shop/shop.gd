extends Control

@export var podium_texture: Texture2D = preload("res://art/units/zergs/grublet.png"):
	set(value):
		podium_texture = value
		if is_instance_valid(_podium_grublet) and is_instance_valid(_twin):
			_update_podium_skin()
@export var podium_grublet_size := Vector2(202, 162)
@export var podium_grublet_offset := Vector2(0, -18)
var _twin: TextureRect
var _podium_grublet: TextureRect

const REF_SIZE := Vector2(1360.0, 768.0)
const TOP_LEFT_TEXTURE: Texture2D = preload("res://art/shop/01-top-left.svg")
const LEFT_PANEL_TEXTURE: Texture2D = preload(
	"res://art/shop/02-sidebar-six-tiles-centered-to-purple.svg"
)
const PODIUM_TEXTURE: Texture2D = preload("res://art/shop/04-podium.svg")
const SLOT_TEXTURE: Texture2D = preload("res://art/morph/nest.svg")
const NEWS_TEXTURE: Texture2D = preload("res://art/shop/06-news.svg")
const SHOP_PANEL_TEXTURE: Texture2D = preload("res://art/shop/07-shop-panel.svg")
const SHOP_BUTTON_TEXTURE: Texture2D = preload("res://art/shop/09-shop-small-button.svg")
const UPGRADE_BUTTON_TEXTURE: Texture2D = preload("res://art/shop/08-shop-button.svg")
const MUTATION_SLOTS_CONTROLLER_SCRIPT: Script = preload("res://shop/MutationSlotsController.gd")
const CONTINUE_TEXTURE: Texture2D = preload("res://art/shop/10-below-shop.svg")
const CONTINUE_FONT: Font = preload("res://AminahsSchoolbookSansSerif-Bold.ttf")
const SCANLINE_OVERLAY_SCRIPT: Script = preload("res://scripts/ScanlineOverlay.gd")
const HOVER_SCALE_MULTIPLIER := 1.10
const HOVER_ANIMATION_TIME := 0.13

class PauseIconDrawer extends Control:
	func _draw() -> void:
		var bar_width := 11.0
		var bar_height := 30.0
		var gap := 6.0
		var total_width := bar_width * 2.0 + gap
		var origin := (size - Vector2(total_width, bar_height)) * 0.5
		for index in range(2):
			var bar_position := origin + Vector2(index * (bar_width + gap), 0.0)
			draw_rect(Rect2(bar_position+Vector2.DOWN*3,Vector2(bar_width,bar_height)),BroodUI.CAST)
			draw_rect(
				Rect2(bar_position, Vector2(bar_width, bar_height)),
				Color(0.045, 0.030, 0.018, 1.0),
				true
			)
			draw_rect(
				Rect2(bar_position + Vector2(2.0, 2.0), Vector2(bar_width - 4.0, bar_height - 4.0)),
				Color(1.0, 1.0, 1.0, 1.0),
				true
			)


const TOP_LEFT_POSITION := Vector2(31.0, 29.0)
const TOP_LEFT_SIZE := Vector2(55.0, 53.0)
const PAUSE_ICON_SIZE := Vector2(100.0,100.0)
const PAUSE_LABEL_GAP := 9.0
const PAUSE_LABEL_SIZE := Vector2(150.0, 34.0)
const PAUSE_FONT_SIZE := 20
const PAUSE_OUTLINE_SIZE := 8
const PAUSE_BOB_HEIGHT := 3.0
const PAUSE_BOB_TIME := 0.16
const PAUSE_STAGGER := 0.055
const LEFT_PANEL_POSITION := Vector2(15.0, 130.0)
const LEFT_PANEL_SIZE := Vector2(90.0, 90.0 * 543.0 / 99.0)
const NEWS_POSITION := Vector2(155.0, 610.0)
const NEWS_WIDTH := 400.0
const PODIUM_POSITION := Vector2(295.0, 256.0)
const PODIUM_SIZE := Vector2(180.0, 150.0)
const SHOP_PANEL_POSITION := Vector2(680.0, 67.0)
const SHOP_PANEL_SIZE := Vector2(665.0, 579.0)
const SHOP_TITLE_POSITION := Vector2(792.5, 72.0)
const SHOP_TITLE_SIZE := Vector2(445.0, 88.0)
const SHOP_TITLE_FONT_SIZE := 56
const SHOP_TITLE_OUTLINE_SIZE := 14
const SHOP_HINT_POSITION := Vector2(865.0, 176.0)
const SHOP_HINT_SIZE := Vector2(295.0, 29.0)
const SHOP_HINT_FONT_SIZE := 16
const SHOP_HINT_OUTLINE_SIZE := 8
const SHOP_HINT_BOB_HEIGHT := 4.0
const SHOP_HINT_BOB_TIME := 0.16
const SHOP_HINT_STAGGER := 0.045
const CONTINUE_POSITION := Vector2(920.0, 665.0)
const CONTINUE_SIZE := Vector2(195.0, 88.0)
const CONTINUE_FONT_SIZE := 30
# Outline thicknesses are in pixels. For MSDF, keep each value within
# half the font size and ensure MSDF Pixel Range >= 2 * the largest value.
const CONTINUE_OUTLINE_SIZE := 18
const RESET_TEXT_OUTLINE_SIZE := 18

# Upgrade widget is placed in the unused lower tray of the shop panel.

# Верхний ряд магазина: кнопка сброса + три компактные карточки.
const B = preload("res://game/scripts/Balance.gd")
var reset_cost := 1
const RESET_POSITION := Vector2(776.0, 244.0)
const RESET_GROUP_SIZE := Vector2(92.0, 108.0)
const RESET_BUTTON_POSITION := Vector2(-25.0, 20.0)
const RESET_BUTTON_SIZE := Vector2(100.0, 50.0)
const RESET_PRICE_SIZE := Vector2(64.0, 26.0)
const RESET_PRICE_GAP := 7.0
const RESET_PRICE_POSITION := Vector2(
	RESET_BUTTON_POSITION.x + (RESET_BUTTON_SIZE.x - RESET_PRICE_SIZE.x) * 0.5,
	RESET_BUTTON_POSITION.y + (RESET_BUTTON_SIZE.y + RESET_PRICE_GAP) * 0.6
)

const ELEMENT_CARD_ORIGIN := Vector2(929.6, 279.0)
const ELEMENT_CARD_SIZE := Vector2(86.0, 86.0)
const ELEMENT_CARD_GAP := 27.8
const ELEMENT_ICON_SIZE := Vector2(76.0, 76.0)
const ICON_IDLE_ROTATION := 0.018
const ICON_IDLE_FLOAT := 1.5
const ELEMENT_FONT_SIZE := 15
const ELEMENT_BUTTON_SIZE := Vector2(64.0, 26.0)
const ELEMENT_BUTTON_POSITION := Vector2((ELEMENT_CARD_SIZE.x - ELEMENT_BUTTON_SIZE.x) * 0.5, 73.0)

const MAX_SHOP_OFFERS := 3


@export_file("*.tscn") var gameplay_scene_path: String = "res://game/scenes/Game.tscn"
var _news_layer: CanvasLayer
var _art_layer: CanvasLayer
var _orbit_layer: CanvasLayer
var _foreground_layer: CanvasLayer
var _podium_grublet_layer: CanvasLayer

var _shop_nodes: Array[Control] = []
var _shop_targets: Dictionary = {}
var _slots_controller: MutationSlotsController
var _element_cards: Array[Control] = []
var _offered_elements: Array[ElementData] = []
var _cards_debug_hidden := false

var _reset_group: Control
var _reset_button: TextureButton
var _reset_label: Label

var _continue_button: TextureButton
var _continue_label: Label
var _shop_title_label: Label
var _shop_hint_container: HBoxContainer
var _shop_hint_glyphs: Array[Label] = []
var _pause_icon: PauseIconDrawer
var _pause_text_container: HBoxContainer
var _pause_glyphs: Array[Label] = []
var _offer_offset := 0
var _embedded := false
var _quota: Label
var _busy := false
var machine: Control
var _purchasing := false
var _game: Node
var _standalone_transition: bool = false

var _modifier_cards: Array[Control] = []
var _modifier_stock: Array[Dictionary] = []
var _offer_faces: Array[Dictionary] = []
var _totals: MutationTotals
const Hatchling = preload("res://mutations/Hatchling.gd")
const WinterWidgets = preload("res://menu/Widgets.gd")
var wardrobe := preload("res://shop/Wardrobe.gd").new()
var wardrobe_button: Button
var alert_clock:=0.
var wardrobe_alert:TextureRect
var _pastime := preload("res://shop/Pastime.gd").new()
var _previous_bits := -1
var _shop_animation_time := 0.0
var _hover_tweens: Dictionary = {}


func _ready() -> void:
	# Единый шрифт по умолчанию для всех подписей интерфейса.
	add_theme_font_override("font", CONTINUE_FONT)
	_build_shop()
	# Restore active recipes on entry, before the first change to a socket.
	_on_slots_changed()
	wardrobe.slots=_slots_controller
	_make_layer(130,"Outfits").add_child(wardrobe)
	_slots_controller.copy_requested.connect(_open_wardrobe)
	var top := Control.new()
	top.mouse_filter=MOUSE_FILTER_IGNORE
	_foreground_layer.add_child(top)
	wardrobe_button=WinterWidgets.make(top,Rect2(0,0,287,54),"Dress",Color("854060"),23,"",_open_wardrobe)
	wardrobe_button.caption=LocaleManager.text("WARDROBE")
	WinterWidgets.picture_on(wardrobe_button,"Emblem",Rect2(11,4,49,44),preload("res://art/queen/crown.svg"))
	wardrobe_alert=WinterWidgets.picture_on(wardrobe_button,"New",Rect2(236,3,45,45),preload("res://art/morph/quest/14.png"))
	wardrobe_alert.pivot_offset=Vector2(22,22)
	wardrobe_alert.hide()
	_hat_badge()
	RunSession.outfit_changed.connect(_hat_badge)
	_track(wardrobe_button)
	_track(_make_texture_rect(_art_layer,"Wallet",preload("res://art/shop/purse.svg")))
	_art_layer.get_node("Wallet").add_child(preload("res://shop/CoinTag.gd").new())
	_podium_grublet_layer.add_child(_inspect)
	get_viewport().size_changed.connect(_layout_shop_ui)
	for layer in [_news_layer,_art_layer,_orbit_layer,_foreground_layer,_podium_grublet_layer]:
		ShopRelief.decorate(layer)
	_layout_shop_ui()
	if not _embedded:
		var scanlines := SCANLINE_OVERLAY_SCRIPT.new() as CanvasLayer
		scanlines.name = "ScanlineOverlay"
		add_child(scanlines)

	_continue_button.disabled = not RunSession.shop_pending
	if not _continue_button.pressed.is_connected(_on_continue_pressed):
		_continue_button.pressed.connect(_on_continue_pressed)

	if gameplay_scene_path.is_empty():
		push_error("Shop: gameplay_scene_path не задан.")
		_continue_button.disabled = true

	if _embedded:
		# Embedded mode keeps the world GroundFog and hides this optional duplicate.
		var shop_fog := get_node_or_null("Fog") as CanvasItem
		if shop_fog != null:
			shop_fog.visible = false

	if not _embedded:
		_standalone_transition = true
		if RunSession.shop_pending:
			prepare_for_entry()
			play_entry()


func configure_embedded_shop(game: Node) -> void:
	_embedded = true
	_game = game


func _register_hover_target(control: Control) -> void:
	control.pivot_offset = control.size * 0.5
	control.set_meta("hover_base_scale", control.scale)
	if not control.mouse_entered.is_connected(_on_hover_entered.bind(control)):
		control.mouse_entered.connect(_on_hover_entered.bind(control))
	if not control.mouse_exited.is_connected(_on_hover_exited.bind(control)):
		control.mouse_exited.connect(_on_hover_exited.bind(control))


func _on_hover_entered(control: Control) -> void:
	if not is_instance_valid(control) or not control.visible:
		return
	if _purchasing and control.name.begins_with("ElementCard_"):
		return
	if control.has_meta("hover_mutation_slot") and not _hover_slot_has_mutation(control):
		return
	Foley.cue("hover")
	_animate_hover_scale(control, true)


func _on_hover_exited(control: Control) -> void:
	if _purchasing and control.name.begins_with("ElementCard_"):
		return
	if is_instance_valid(control):
		_animate_hover_scale(control, false)


func _hover_slot_has_mutation(control: Control) -> bool:
	var slot_index: int = control.get_meta("hover_mutation_slot", -1)
	if control.name.begins_with("OrbitSlot_"):
		return (
			_slots_controller != null
			and _slots_controller.is_game_slot_unlocked(slot_index)
			and _slots_controller.has_game_item(slot_index)
		)
	return (
		_slots_controller != null
		and _slots_controller.has_inventory_item(slot_index)
	)


func _animate_hover_scale(control: Control, hovered: bool) -> void:
	var previous_tween: Tween = _hover_tweens.get(control) as Tween
	if is_instance_valid(previous_tween) and previous_tween.is_running():
		previous_tween.kill()
	var base_scale: Vector2 = control.get_meta("hover_base_scale", control.scale)
	var target_scale := base_scale * HOVER_SCALE_MULTIPLIER if hovered else base_scale
	var tween := create_tween()
	_hover_tweens[control] = tween
	tween.tween_property(control, "scale", target_scale, HOVER_ANIMATION_TIME).set_trans(
		Tween.TRANS_CUBIC
	).set_ease(Tween.EASE_OUT)


func _reset_hover_scale(control: Control) -> void:
	var previous_tween: Tween = _hover_tweens.get(control) as Tween
	if is_instance_valid(previous_tween) and previous_tween.is_running():
		previous_tween.kill()
	control.scale = control.get_meta("hover_base_scale", control.scale)


func _populate_animated_glyphs(
	text_value: String,
	container: HBoxContainer,
	glyphs: Array[Label],
	holder_prefix: String,
	glyph_prefix: String,
	font_size: int,
	outline_size: int,
	height: float,
	bob_height: float,
	bob_time: float,
	stagger: float,
	centered: bool
) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
	glyphs.clear()
	container.alignment = (
		BoxContainer.ALIGNMENT_CENTER if centered else BoxContainer.ALIGNMENT_BEGIN
	)

	for index in range(text_value.length()):
		var glyph_text := text_value.substr(index, 1)
		var glyph_width := CONTINUE_FONT.get_string_size(
			glyph_text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size
		).x
		var holder := Control.new()
		holder.name = "%s_%02d" % [holder_prefix, index]
		holder.custom_minimum_size = Vector2(
			maxf(glyph_width + (1.0 if centered else 2.0), 3.0 if centered else 4.0),
			height
		)
		container.add_child(holder)

		var glyph := Label.new()
		glyph.name = "%s_%02d" % [glyph_prefix, index]
		glyph.text = glyph_text
		glyph.position = Vector2.ZERO
		glyph.size = holder.custom_minimum_size
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph.add_theme_font_override("font", CONTINUE_FONT)
		glyph.add_theme_font_size_override("font_size", font_size)
		glyph.add_theme_color_override("font_color", Color.WHITE)
		glyph.add_theme_color_override("font_outline_color", Color.BLACK)
		glyph.add_theme_constant_override("outline_size", outline_size)
		BroodUI.style(glyph,font_size)
		holder.add_child(glyph)
		glyphs.append(glyph)

		if not centered or not glyph_text.strip_edges().is_empty():
			var bob_tween := glyph.create_tween().set_loops()
			bob_tween.tween_interval(3.2+float(index)*stagger)
			bob_tween.tween_property(
				glyph, "position:y", -bob_height*0.43, bob_time*2.7
			).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			bob_tween.tween_property(
				glyph, "position:y", 0.0, bob_time*2.7
			).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _retranslate_interface() -> void:
	if wardrobe_button:
		wardrobe_button.caption=LocaleManager.text("WARDROBE")
		wardrobe_button.queue_redraw()
	if is_instance_valid(_shop_title_label):
		_shop_title_label.text = LocaleManager.text("SHOP_TITLE")
	if is_instance_valid(_continue_label):
		_continue_label.text = LocaleManager.text("SHOP_CONTINUE")
	if is_instance_valid(_reset_label):
		_reset_label.text = LocaleManager.text("SHOP_RESET")
	if is_instance_valid(_pause_text_container):
		_populate_animated_glyphs(
			LocaleManager.text("SHOP_PAUSE"), _pause_text_container,
			_pause_glyphs, "PauseGlyphHolder", "PauseGlyph", PAUSE_FONT_SIZE,
			PAUSE_OUTLINE_SIZE, PAUSE_LABEL_SIZE.y, PAUSE_BOB_HEIGHT,
			PAUSE_BOB_TIME, PAUSE_STAGGER, false
		)
	if is_instance_valid(_continue_button):
		_shop_hint_container.set_meta("guide","")
		_refresh_quota()
		_layout_shop_ui()


func _build_shop() -> void:
	_news_layer = _make_layer(19, "ShopNewsLayer")
	_art_layer = _make_layer(20, "ShopArtLayer")
	_orbit_layer = _make_layer(21, "ShopOrbitLayer")
	_foreground_layer = _make_layer(22, "ShopForegroundLayer")
	# Dedicated top-most canvas layer: keep the shop creature above the podium,
	# mutation slots, highlights, and all other shop UI.
	_podium_grublet_layer = _make_layer(128, "PodiumGrubletOverlayLayer")

	var ink := ColorRect.new()
	ink.name = "SporeInk"
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pigment := ShaderMaterial.new()
	pigment.shader = preload("res://shop/Ink.gdshader")
	ink.material = pigment
	_news_layer.add_child(ink)
	_track(ink)
	var news := _make_texture_rect(_news_layer, "NewsUnderPodiumAndOrbit", NEWS_TEXTURE)
	news.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_track(news)
	_totals = MutationTotals.new()
	news.add_child(_totals)
	_totals.setup(CONTINUE_FONT)

	_track(_make_texture_rect(_art_layer, "LeftSixSlotPanel", LEFT_PANEL_TEXTURE))
	_track(_make_texture_rect(_art_layer, "Podium", PODIUM_TEXTURE))
	_podium_grublet = _make_texture_rect(_podium_grublet_layer, "PodiumGrublet", podium_texture)
	_podium_grublet.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_track(_podium_grublet)
	var bed := preload("res://shop/Habitat.gd").new()
	bed.name = "Habitat"
	_podium_grublet.add_child(bed)
	_twin = _make_texture_rect(_podium_grublet_layer, "PodiumTwin", podium_texture)
	_twin.stretch_mode = _podium_grublet.stretch_mode
	_track(_twin)
	for pet in [_podium_grublet,_twin]:
		var animal := Hatchling.new()
		animal.sibling = pet==_twin
		pet.add_child(animal)
		pet.self_modulate.a=0.
	_pastime.style=RunSession.current_wave-3
	_pastime.name="Pastime"
	_podium_grublet_layer.add_child(_pastime)
	_track(_make_texture_rect(_art_layer, "ShopPanel", SHOP_PANEL_TEXTURE))
	_track(_make_texture_rect(_foreground_layer, "TopLeftControlPlaceholder", TOP_LEFT_TEXTURE))
	_build_shop_headings()
	_build_pause_control()

	_slots_controller = MUTATION_SLOTS_CONTROLLER_SCRIPT.new() as MutationSlotsController
	_slots_controller.name = "MutationSlotsController"
	add_child(_slots_controller)
	_slots_controller.hover_target_created.connect(_register_hover_target)
	_slots_controller.ui_control_created.connect(_track)
	_slots_controller.slots_changed.connect(_on_slots_changed)
	_slots_controller.setup(
		_orbit_layer,
		_foreground_layer,
		CONTINUE_FONT,
		UPGRADE_BUTTON_TEXTURE,
		SHOP_BUTTON_TEXTURE,
		_interaction_locked
	)
	_update_podium_skin()
	RunSession.coins_changed.connect(_funds_changed)
	_build_reset_control()
	_build_element_cards()
	_quota = Label.new()
	_quota.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quota.size = Vector2(142,96)
	_quota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quota.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_quota.add_theme_font_override("font",CONTINUE_FONT)
	_quota.add_theme_font_size_override("font_size",18)
	_quota.add_theme_constant_override("outline_size",5)
	_quota.modulate = Color("ffdd98")
	_art_layer.add_child(_quota)
	_track(_quota)
	_refresh_quota()

	_continue_button = TextureButton.new()
	_continue_button.name = "ContinueButton"
	_continue_button.texture_normal = CONTINUE_TEXTURE
	_continue_button.texture_pressed = CONTINUE_TEXTURE
	_continue_button.texture_hover = CONTINUE_TEXTURE
	_continue_button.texture_disabled = CONTINUE_TEXTURE
	_continue_button.ignore_texture_size = true
	_continue_button.stretch_mode = TextureButton.STRETCH_SCALE
	_continue_button.focus_mode = Control.FOCUS_NONE
	_continue_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_foreground_layer.add_child(_continue_button)
	_track(_continue_button)
	_register_hover_target(_continue_button)

	_continue_label = Label.new()
	_continue_label.name = "ContinueText"
	_continue_label.text = LocaleManager.text("SHOP_CONTINUE")
	_continue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_continue_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_continue_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_continue_button.add_child(_continue_label)
	_continue_label.add_theme_font_override("font", CONTINUE_FONT)
	_continue_label.add_theme_color_override("font_color", Color.WHITE)
	_continue_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_continue_label.add_theme_constant_override("outline_size", CONTINUE_OUTLINE_SIZE)


func _build_shop_headings() -> void:
	_shop_title_label = Label.new()
	_shop_title_label.name = "ShopTitle"
	_shop_title_label.text = LocaleManager.text("SHOP_TITLE")
	_shop_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shop_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_shop_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shop_title_label.add_theme_font_override("font", CONTINUE_FONT)
	_shop_title_label.add_theme_color_override("font_color", Color.WHITE)
	_shop_title_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_foreground_layer.add_child(_shop_title_label)
	_track(_shop_title_label)

	# HBox keeps the word centered while each glyph bobs independently.
	_shop_hint_container = HBoxContainer.new()
	_shop_hint_container.name = "ShopHintAnimatedText"
	_shop_hint_container.alignment = BoxContainer.ALIGNMENT_CENTER
	_shop_hint_container.add_theme_constant_override("separation", 0)
	_shop_hint_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foreground_layer.add_child(_shop_hint_container)
	_track(_shop_hint_container)

	_populate_animated_glyphs(
		LocaleManager.text("SHOP_HINT"),
		_shop_hint_container,
		_shop_hint_glyphs,
		"GlyphHolder",
		"Glyph",
		SHOP_HINT_FONT_SIZE,
		SHOP_HINT_OUTLINE_SIZE,
		24.0,
		SHOP_HINT_BOB_HEIGHT,
		SHOP_HINT_BOB_TIME,
		SHOP_HINT_STAGGER,
		true
	)


func _build_pause_control() -> void:
	_pause_icon = PauseIconDrawer.new()
	_pause_icon.name = "PauseIcon"
	_pause_icon.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_icon.gui_input.connect(_pause_input)
	_pause_icon.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_foreground_layer.add_child(_pause_icon)
	_track(_pause_icon)

	_pause_text_container = HBoxContainer.new()
	_pause_text_container.name = "PauseAnimatedText"
	_pause_text_container.alignment = BoxContainer.ALIGNMENT_BEGIN
	_pause_text_container.add_theme_constant_override("separation", 0)
	_pause_text_container.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_text_container.gui_input.connect(_pause_input)
	_pause_text_container.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_foreground_layer.add_child(_pause_text_container)
	_track(_pause_text_container)

	_populate_animated_glyphs(
		LocaleManager.text("SHOP_PAUSE"),
		_pause_text_container,
		_pause_glyphs,
		"PauseGlyphHolder",
		"PauseGlyph",
		PAUSE_FONT_SIZE,
		PAUSE_OUTLINE_SIZE,
		PAUSE_LABEL_SIZE.y,
		PAUSE_BOB_HEIGHT,
		PAUSE_BOB_TIME,
		PAUSE_STAGGER,
		false
	)


func _build_reset_control() -> void:
	_reset_group = Control.new()
	_reset_group.name = "ResetOffer"
	_reset_group.size = RESET_GROUP_SIZE
	_art_layer.add_child(_reset_group)
	_track(_reset_group)

	_reset_button = TextureButton.new()
	_reset_button.name = "ResetButton"
	# Используем ту же маленькую плашку, что и для цены карточки.
	_reset_button.texture_normal = SHOP_BUTTON_TEXTURE
	_reset_button.texture_pressed = SHOP_BUTTON_TEXTURE
	_reset_button.texture_hover = SHOP_BUTTON_TEXTURE
	_reset_button.texture_disabled = SHOP_BUTTON_TEXTURE
	_reset_button.ignore_texture_size = true
	_reset_button.stretch_mode = TextureButton.STRETCH_SCALE
	_reset_button.focus_mode = Control.FOCUS_NONE
	_reset_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_reset_button.position = RESET_BUTTON_POSITION
	_reset_button.size = RESET_BUTTON_SIZE
	_reset_button.add_theme_font_override("font", CONTINUE_FONT)
	_reset_button.add_theme_color_override("font_color", Color.WHITE)
	_reset_button.add_theme_color_override("font_outline_color", Color.BLACK)
	_reset_group.add_child(_reset_button)
	_register_hover_target(_reset_button)
	_reset_button.pressed.connect(_on_reset_pressed)

	_reset_label = Label.new()
	_reset_label.name = "ResetText"
	_reset_label.text = LocaleManager.text("SHOP_RESET")
	_reset_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reset_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reset_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_reset_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reset_label.add_theme_font_override("font", CONTINUE_FONT)
	_reset_label.add_theme_font_size_override("font_size", 16)
	_reset_label.add_theme_color_override("font_color", Color.WHITE)
	_reset_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_reset_label.add_theme_constant_override("outline_size", RESET_TEXT_OUTLINE_SIZE)
	_reset_button.add_child(_reset_label)

	var price_plaque := TextureRect.new()
	price_plaque.name = "ResetPricePlaque"
	price_plaque.texture = SHOP_BUTTON_TEXTURE
	price_plaque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	price_plaque.stretch_mode = TextureRect.STRETCH_SCALE
	price_plaque.position = RESET_PRICE_POSITION
	price_plaque.size = RESET_PRICE_SIZE
	price_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_plaque.position -= RESET_BUTTON_POSITION
	_reset_button.add_child(price_plaque)

	var price := preload("res://shop/CoinTag.gd").new()
	price.amount = reset_cost
	price_plaque.add_child(price)


func _build_element_cards() -> void:
	for i in range(MAX_SHOP_OFFERS):
		var card := Control.new()
		card.name = "ElementCard_%02d" % (i + 1)
		card.size = ELEMENT_CARD_SIZE
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(_on_element_card_gui_input.bind(i))
		_art_layer.add_child(card)
		_element_cards.append(card)
		_track(card)
		_register_hover_target(card)

		var background := TextureRect.new()
		background.name = "CardBackground"
		background.texture = SLOT_TEXTURE
		background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		background.stretch_mode = TextureRect.STRETCH_SCALE
		background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(background)

		var icon := TextureRect.new()
		icon.name = "ElementIcon"
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(
			(ELEMENT_CARD_SIZE.x - ELEMENT_ICON_SIZE.x) * 0.5,
			(ELEMENT_CARD_SIZE.y - ELEMENT_ICON_SIZE.y) * 0.5 - 6.0
		)
		icon.size = ELEMENT_ICON_SIZE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.pivot_offset = ELEMENT_ICON_SIZE * 0.5
		icon.set_meta("idle_base_position", icon.position)
		icon.set_meta("idle_phase", randf_range(0.0, TAU))
		card.add_child(icon)
		ShopRelief.mount(icon)

		var button := TextureButton.new()
		button.name = "BuyButton"
		button.texture_normal = SHOP_BUTTON_TEXTURE
		button.texture_pressed = SHOP_BUTTON_TEXTURE
		button.texture_hover = SHOP_BUTTON_TEXTURE
		button.texture_disabled = SHOP_BUTTON_TEXTURE
		button.ignore_texture_size = true
		button.stretch_mode = TextureButton.STRETCH_SCALE
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.position = ELEMENT_BUTTON_POSITION
		button.size = ELEMENT_BUTTON_SIZE
		card.add_child(button)
		_add_price_hitbox(button, _on_element_card_gui_input.bind(i))

		var price := preload("res://shop/CoinTag.gd").new()
		price.name = "PriceText"
		button.add_child(price)

	_build_modifier_cards()
	_update_offers(maxi(0,RunSession.current_wave-2)*3)


func _build_modifier_cards() -> void:
	for i in MAX_SHOP_OFFERS:
		var card := Control.new()
		card.name = "ModifierCard_%02d" % (i + 1)
		card.size = Vector2(68, 68)
		card.pivot_offset = card.size * 0.5
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(_modifier_input.bind(i))
		_art_layer.add_child(card)
		_modifier_cards.append(card)
		_track(card)
		_register_hover_target(card)
		var button := _element_cards[i].get_node("BuyButton").duplicate() as TextureButton
		button.position = Vector2((68 - button.size.x) * 0.5, 55)
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.z_index = 5
		button.get_node("PriceText").amount = 0
		card.add_child(button)
		button.get_node("PriceHit").free()
		_add_price_hitbox(button, _modifier_input.bind(i))


func _add_price_hitbox(button: Control, callback: Callable) -> void:
	var hit := Control.new()
	hit.name = "PriceHit"
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_child(hit)
	hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit.gui_input.connect(callback)


func _roll_modifiers() -> void:
	_modifier_stock.clear()
	_offer_faces.clear()
	var wave := RunSession.current_wave if RunSession.final_stop else RunSession.current_wave-1
	for i in _modifier_cards.size():
		_offer_faces.append({})
		var record := MutationSockets.offer(wave)
		_modifier_stock.append(record)
		var card := _modifier_cards[i]
		card.get_node("BuyButton/PriceText").amount=B.cost(record)
		card.visible = true
		card.modulate.a = 1.0
		card.scale = Vector2.ONE * _get_scale_factor()
		card.set_meta("hover_base_scale", card.scale)
		for old in card.get_children():
			if old is ModifierTile:
				card.remove_child(old)
				old.queue_free()
		var tile := ModifierTile.new()
		tile.setup(record, true)
		card.add_child(tile)
		tile.size = card.size


func _refresh_quota() -> void:
	var n := RunSession.mutation_sockets.reserve.size()
	_quota.text = "" if n == 0 else LocaleManager.text("RESERVE") % n
	var guide := LocaleManager.text("SHOP_HINT")
	if guide!=_shop_hint_container.get_meta("guide",""):
		_shop_hint_container.set_meta("guide",guide)
		_populate_animated_glyphs(guide,_shop_hint_container,_shop_hint_glyphs,"Hint","Letter",13 if guide.length()>22 else SHOP_HINT_FONT_SIZE,SHOP_HINT_OUTLINE_SIZE,24.0,SHOP_HINT_BOB_HEIGHT,SHOP_HINT_BOB_TIME,SHOP_HINT_STAGGER,true)


func _modifier_input(event: InputEvent, index: int) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if _interaction_locked(): return
	var card := _modifier_cards[index]
	if not card.visible or _modifier_stock[index].is_empty():
		return
	get_viewport().set_input_as_handled()
	if not RunSession.spend(B.cost(_modifier_stock[index])): return
	Foley.cue("buy")
	_purchasing = true
	_reset_hover_scale(card)
	# Reserve this offer before the first await. The price and tile share the same handler.
	var record := _modifier_stock[index]
	_modifier_stock[index] = {}
	card.hide()
	_inspect.hide()
	var purchased := true
	if _slots_controller.can_stock():
		purchased = await _slots_controller.add_purchased_modifier(record, card)
		if not purchased:
			RunSession.coins+=B.cost(record)
			_modifier_stock[index] = record
			card.show()
	else:
		RunSession.mutation_sockets.reserve.append(record)
		_refresh_quota()
		var ping := _quota.create_tween()
		_quota.modulate = Color("89ffcb")
		ping.tween_property(_quota,"modulate",Color("ffdd98"),0.25)
	if purchased:
		if record.tier>=2: Foley.cue(["coin","insert","link","unlock","curse","collect"][record.tier])
		RunSession.purchased_orbs.append(record.duplicate(true))
	_purchasing = false
	_refresh_all_element_cards()
	_refresh_reset_button_state()


func _get_available_elements() -> Array[ElementData]:
	var available: Array[ElementData] = []
	var seen := {}
	for data in ElementInventory.get_catalog():
		if data == null or data.element_id == &"" or seen.has(data.element_id):
			continue
		seen[data.element_id] = true
		if not ElementInventory.is_owned(data.element_id):
			available.append(data)
	return available


func _update_offers(start_offset: int) -> void:
	_roll_modifiers()
	var available := _get_available_elements()
	_offered_elements.clear()
	_offer_offset = posmod(start_offset, available.size()) if not available.is_empty() else 0
	for i in range(mini(_element_cards.size(), available.size())):
		_offered_elements.append(available[(_offer_offset + i) % available.size()])
	_refresh_all_element_cards()
	_refresh_reset_button_state()

func _refresh_all_element_cards() -> void:
	for i in range(_element_cards.size()):
		var data: ElementData = null
		if i < _offered_elements.size():
			data = _offered_elements[i]
		_refresh_element_card(i, data)


func _refresh_element_card(index: int, data: ElementData) -> void:
	var card := _element_cards[index]
	var icon := card.get_node("ElementIcon") as TextureRect
	var button := card.get_node("BuyButton") as TextureButton
	var price_label := card.get_node("BuyButton/PriceText")
	card.modulate.a = 1.0
	card.scale = Vector2.ONE * _get_scale_factor()
	card.pivot_offset = card.size * 0.5
	card.set_meta("hover_base_scale", card.scale)
	if data == null:
		card.visible = false
		icon.texture = null
		button.disabled = true
		price_label.amount = 0
		return
	card.visible = not _cards_debug_hidden
	icon.texture = data.icon
	if icon.material == null:
		var foil := ShaderMaterial.new()
		foil.shader = preload("res://shop/Foil.gdshader")
		icon.material = foil
	icon.visible = true
	button.disabled = (
		ElementInventory.is_owned(data.element_id) or data.price>RunSession.coins or not _slots_controller.can_buy_mutation()
	)
	price_label.amount = maxi(data.price, 0)
	card.mouse_default_cursor_shape = (
		Control.CURSOR_ARROW if button.disabled else Control.CURSOR_POINTING_HAND
	)


func _refresh_reset_button_state() -> void:
	if not is_instance_valid(_reset_button):
		return
	var catalogue := ElementInventory.get_catalog()
	_reset_button.get_node("ResetPricePlaque").get_child(0).amount=0 if RunSession.family.free>0 else reset_cost
	_reset_button.disabled = _purchasing or catalogue.is_empty() or (RunSession.family.free<=0 and RunSession.coins<reset_cost)
	_reset_button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND if not _reset_button.disabled else Control.CURSOR_ARROW
	)


func _on_reset_pressed() -> void:
	if _interaction_locked():
		return
	if RunSession.family.free>0: RunSession.family.free-=1
	else:
		if not RunSession.spend(reset_cost): return
		reset_cost=mini(3,reset_cost+1)
	Foley.cue("deal")
	_purchasing = true
	_refresh_reset_button_state()
	await _fade_offer_cards(false)
	_update_offers(_offer_offset + 1)
	await _fade_offer_cards(true)
	_purchasing = false
	_refresh_reset_button_state()


func _fade_offer_cards(showing: bool) -> void:
	var tween: Tween
	for card in _element_cards + _modifier_cards:
		if not card.visible:
			continue
		_reset_hover_scale(card)
		if tween == null:
			tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		var base: Vector2 = card.scale
		if showing:
			card.scale = base * 0.94
			card.modulate.a = 0.0
		tween.tween_property(card, "scale", base if showing else base * 0.94, 0.16)
		tween.tween_property(card, "modulate:a", 1.0 if showing else 0.0, 0.16)
	if tween != null:
		await tween.finished


func _interaction_locked() -> bool:
	return wardrobe.visible or _busy or _purchasing or (machine and machine.expanded) or (_slots_controller != null and _slots_controller.is_busy)
func _on_element_card_gui_input(event: InputEvent, index: int) -> void:
	if _purchasing or index < 0 or index >= _offered_elements.size():
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			get_viewport().set_input_as_handled()
			_purchase_element(index)


func _purchase_element(index: int) -> void:
	if index < 0 or index >= _offered_elements.size() or _interaction_locked():
		return
	if _slots_controller == null or not _slots_controller.can_buy_mutation():
		return
	var data: ElementData = _offered_elements[index]
	if data == null or ElementInventory.is_owned(data.element_id):
		return
	if not ElementInventory.purchase(data):
		return

	Foley.cue("buy")
	_purchasing = true
	_refresh_reset_button_state()
	var card := _element_cards[index]
	_reset_hover_scale(card)
	_slots_controller.make_room_for_mutation()
	await _slots_controller.add_purchased_element(data, card, _offer_faces[index])
	_offered_elements[index] = null
	_purchasing = false
	_refresh_all_element_cards()
	_refresh_reset_button_state()


func _process(delta: float) -> void:
	if wardrobe_alert:
		alert_clock+=delta
		wardrobe_alert.visible=not RunSession.closet.fresh.is_empty() and not wardrobe.visible
		var beat:=maxf(0.,1.-fmod(alert_clock,2.4)*1.32) if wardrobe_alert.visible else 0.
		wardrobe_button.rotation=.016*sin(alert_clock*47.)*beat
		wardrobe_alert.scale=Vector2.ONE*(1.+.21*beat)
		wardrobe_alert.rotation=.24*sin(alert_clock*29.)*beat
	if _busy or wardrobe.visible or (machine and machine.expanded):
		if _pastime.active: _pastime.cancel()
	else:
		_pastime.advance(delta)
		if _pastime.wait_time<=0.: _start_pastime()
	for pet in [_podium_grublet,_twin]:
		var t := _shop_animation_time * 2.7 + (1.7 if pet==_twin else 0.0)
		var breath := 0.032*sin(t)+0.045*pow(maxf(0.0,sin(t*0.46)),12)
		pet.pivot_offset = pet.size*Vector2(0.5,0.87)
		pet.scale = Vector2(1.0-breath*0.65,1.0+breath)
		pet.rotation = 0.028*sin(t*0.55)
	if not machine or not machine.expanded: _inspect_cursor()
	_shop_animation_time += delta
	var t_idle := _shop_animation_time
	if not _busy:
		# Unmoving hit areas and prices. All drift is confined to the art.
		_shop_title_label.pivot_offset = _shop_title_label.size*0.5
		_shop_title_label.scale = Vector2.ONE*(1.0+0.009*sin(t_idle*1.34))
		for part in [_continue_label,_reset_label,_slots_controller._upgrade_button_label,_pause_icon,_art_layer.get_node("Wallet"),_art_layer.get_node("ShopPanel"),_totals.get_parent(),_art_layer.get_node("LeftSixSlotPanel"),_art_layer.get_node("Podium")]:
			var u := (1+sin(t_idle*1.22+part.get_index()*0.8))*0.5
			part.self_modulate = Color(1.0+u*0.047,1.0+u*0.033,1.0+u*0.018)
	for i in _modifier_cards.size():
		var card := _modifier_cards[i]
		if card.visible:
			for tile in card.get_children():
				if tile is ModifierTile:
					tile.rotation = sin(t_idle*1.45+i)*0.044
					tile.position.y = sin(t_idle*1.6+i)*1.5
	_update_shop_icon_idle_animation()


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return

	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	if key_event.keycode == KEY_1 or key_event.keycode == KEY_KP_1:
		_cards_debug_hidden = true
		_apply_card_debug_visibility()
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_2 or key_event.keycode == KEY_KP_2:
		_cards_debug_hidden = false
		_apply_card_debug_visibility()
		get_viewport().set_input_as_handled()


func _apply_card_debug_visibility() -> void:
	for i in range(_element_cards.size()):
		var has_offer := i < _offered_elements.size() and _offered_elements[i] != null
		_element_cards[i].visible = has_offer and not _cards_debug_hidden


func _update_shop_icon_idle_animation() -> void:
	for i in range(_element_cards.size()):
		var card := _element_cards[i]
		var icon := card.get_node_or_null("ElementIcon") as TextureRect
		if icon == null:
			continue
		var base_position: Vector2 = icon.get_meta("idle_base_position", Vector2.ZERO)
		var phase := _shop_animation_time * 1.8 + float(icon.get_meta("idle_phase", 0.0))
		icon.position = base_position + Vector2(0.0, sin(phase) * ICON_IDLE_FLOAT)
		icon.rotation = sin(phase * 0.72) * ICON_IDLE_ROTATION


func _update_podium_skin() -> void:
	var equipped := ElementInventory.get_equipped_elements()
	var styles = preload("res://mutations/Styles.gd")
	_podium_grublet.texture = styles.form(styles.mask(equipped),podium_texture)
	_podium_grublet.material = ElementInventory.active_skin(equipped)
	_podium_grublet.get_node("Habitat").set_items(equipped)
	_twin.texture = _podium_grublet.texture
	_twin.material = _podium_grublet.material
	var bits: int=styles.mask(equipped)
	_twin.visible = (bits & styles.TWIN) != 0
	for pet in [_podium_grublet,_twin]:
		var doll = pet.get_node("Hatchling")
		doll.set_process(pet.visible)
		doll.dress(bits,pet.material)
		doll._process(0.)
	if bits!=_previous_bits:
		_pastime.cancel()
		if bits and _previous_bits>=0 and not _busy: _start_pastime()
		_previous_bits=bits

func _start_pastime() -> void:
	var pet := _twin if _twin.visible and _pastime.style%2==1 else _podium_grublet
	_pastime.start(pet.get_node("Hatchling"))


func _on_slots_changed() -> void:
	RunSession.sync_closet()
	RunSession.family.scan(RunSession.mutation_sockets,MutationSockets.current())
	RunSession.outfit_changed.emit()
	_refresh_quota()
	_totals.refresh()
	_update_podium_skin()
	if not _purchasing:
		_refresh_all_element_cards()
		_refresh_reset_button_state()
	_refresh_grublets()


func _refresh_grublets() -> void:
	for node in get_tree().get_nodes_in_group(&"grublets"):
		if is_instance_valid(node) and node.has_method("refresh_elements"):
			node.call("refresh_elements")


func _track(control: Control) -> void:
	_shop_nodes.append(control)


func _make_layer(layer_index: int, layer_name: String) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = layer_name
	layer.layer = layer_index
	add_child(layer)
	return layer


func _make_texture_rect(
	parent_layer: CanvasLayer, node_name: String, texture: Texture2D
) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_layer.add_child(rect)
	return rect


func _layout_shop_ui() -> void:
	if not is_instance_valid(_continue_button):
		return

	var scale_factor := _get_scale_factor()
	if wardrobe_button:
		wardrobe_button.pivot_offset=Vector2.ZERO
		wardrobe_button.position=Vector2(456,21)*scale_factor
		wardrobe_button.scale=Vector2.ONE*scale_factor
	_set_rect(
		_news_layer.get_node("NewsUnderPodiumAndOrbit") as Control,
		NEWS_POSITION,
		_news_size(),
		scale_factor
	)
	_set_rect(
		_art_layer.get_node("LeftSixSlotPanel") as Control,
		LEFT_PANEL_POSITION,
		LEFT_PANEL_SIZE,
		scale_factor
	)
	_set_rect(_art_layer.get_node("Wallet"),Vector2(1174,166),Vector2(140,40),scale_factor)
	_set_rect(_art_layer.get_node("Podium") as Control, PODIUM_POSITION, PODIUM_SIZE, scale_factor)
	var center := PODIUM_POSITION + PODIUM_SIZE * 0.5 + podium_grublet_offset
	_set_rect(_podium_grublet, center - podium_grublet_size * 0.5, podium_grublet_size, scale_factor)
	_set_rect(_twin, center - podium_grublet_size * 0.5, podium_grublet_size, scale_factor)
	_set_rect(
		_art_layer.get_node("ShopPanel") as Control,
		SHOP_PANEL_POSITION,
		SHOP_PANEL_SIZE,
		scale_factor
	)
	_set_rect(
		_foreground_layer.get_node("TopLeftControlPlaceholder") as Control,
		TOP_LEFT_POSITION,
		TOP_LEFT_SIZE,
		scale_factor
	)
	_pause_icon.position = (
		(TOP_LEFT_POSITION + (TOP_LEFT_SIZE - PAUSE_ICON_SIZE) * 0.5) * scale_factor
	).round()
	_pause_icon.size = (PAUSE_ICON_SIZE * scale_factor).round()
	_pause_text_container.position = (
		Vector2(
			TOP_LEFT_POSITION.x + TOP_LEFT_SIZE.x + PAUSE_LABEL_GAP,
			TOP_LEFT_POSITION.y + (TOP_LEFT_SIZE.y - PAUSE_LABEL_SIZE.y) * 0.5 + 4.0
		) * scale_factor
	).round()
	_pause_text_container.size = PAUSE_LABEL_SIZE
	_pause_text_container.scale = Vector2.ONE * scale_factor
	_pause_text_container.pivot_offset = Vector2.ZERO
	_set_rect(_continue_button, CONTINUE_POSITION, CONTINUE_SIZE, scale_factor)
	_continue_button.pivot_offset = _continue_button.size * 0.5
	_continue_button.set_meta("hover_base_scale", Vector2.ONE)

	_set_rect(_shop_title_label, SHOP_TITLE_POSITION, SHOP_TITLE_SIZE, scale_factor)
	BroodUI.style(_shop_title_label,roundi(49*scale_factor),Color("ffdf9e"))
	BroodUI.style(_continue_label,roundi(29*scale_factor))
	_continue_label.position.y = -1*scale_factor
	BroodUI.style(_reset_label,16)
	_reset_label.position.y = -4
	_shop_hint_container.position = (SHOP_HINT_POSITION * scale_factor).round()
	_shop_hint_container.size = SHOP_HINT_SIZE
	_shop_hint_container.scale = Vector2.ONE * scale_factor
	_shop_hint_container.pivot_offset = Vector2.ZERO

	_reset_group.position = (RESET_POSITION * scale_factor).round()
	_reset_group.size = RESET_GROUP_SIZE
	_reset_group.scale = Vector2.ONE * scale_factor
	_reset_group.pivot_offset = Vector2.ZERO
	_reset_button.set_meta("hover_base_scale", Vector2.ONE)

	for i in range(_element_cards.size()):
		var card := _element_cards[i]
		card.position = (
			(
				(ELEMENT_CARD_ORIGIN + Vector2((ELEMENT_CARD_SIZE.x + ELEMENT_CARD_GAP) * i, 0.0))
				* scale_factor
			)
			. round()
		)
		card.position -= ELEMENT_CARD_SIZE * 0.5
		card.size = ELEMENT_CARD_SIZE
		card.scale = Vector2.ONE * scale_factor
		card.pivot_offset = card.size * 0.5
		card.set_meta("hover_base_scale", card.scale)

	_totals.scale = Vector2.ONE * scale_factor
	_quota.position = (SHOP_PANEL_POSITION+Vector2(10,273))*scale_factor
	_quota.scale = Vector2.ONE*scale_factor
	for i in _modifier_cards.size():
		var card := _modifier_cards[i]
		var modifier_center := SHOP_PANEL_POSITION + Vector2(227 + i * 106, 365) * SHOP_PANEL_SIZE / Vector2(666, 581)
		card.position = (modifier_center * scale_factor - card.size * 0.5).round()
		card.scale = Vector2.ONE * scale_factor
		card.set_meta("hover_base_scale", card.scale)
	if _slots_controller != null:
		_slots_controller.layout(scale_factor, PODIUM_POSITION, PODIUM_SIZE)
		var ink := _news_layer.get_node("SporeInk") as ColorRect
		var screen := get_viewport_rect().size
		ink.material.set_shader_parameter("origin",(PODIUM_POSITION+PODIUM_SIZE*0.5)*scale_factor/screen)
		ink.material.set_shader_parameter("ratio",screen.x/screen.y)
		ink.material.set_shader_parameter("orbit",_slots_controller.orbit_radii.x*scale_factor/screen.y)


func _news_size() -> Vector2:
	var source := Vector2(NEWS_TEXTURE.get_size())
	var aspect := source.y / maxf(source.x, 1.0)
	return Vector2(NEWS_WIDTH, NEWS_WIDTH * aspect)


func _get_scale_factor() -> float:
	var viewport_size := get_viewport().get_visible_rect().size
	return minf(viewport_size.x / REF_SIZE.x, viewport_size.y / REF_SIZE.y)


func _set_rect(
	control: Control, ref_position: Vector2, ref_size: Vector2, scale_factor: float
) -> void:
	control.position = (ref_position * scale_factor).round()
	control.size = (ref_size * scale_factor).round()


func prepare_for_entry() -> void:
	_busy = true
	_shop_targets.clear()
	for node in _shop_nodes:
		if not is_instance_valid(node):
			continue
		_shop_targets[node] = node.position
		node.modulate.a = 0.0
		node.position += _entry_offset(node)
	_continue_button.disabled = true


func play_entry() -> void:
	Foley.cue("open")
	var tween := create_tween().set_parallel(true)
	for node in _shop_nodes:
		if not is_instance_valid(node):
			continue
		var target: Vector2 = _shop_targets.get(node, node.position)
		tween.tween_property(node, "position", target, 0.42).set_trans(Tween.TRANS_BACK).set_ease(
			Tween.EASE_OUT
		)
		tween.tween_property(node, "modulate:a", 1.0, 0.32).set_trans(Tween.TRANS_SINE).set_ease(
			Tween.EASE_OUT
		)
	await tween.finished
	_busy = false
	_continue_button.disabled = not RunSession.shop_pending
	if RunSession.machine_ready() and not machine:
		machine = preload("res://shop/RoyalReels.gd").new()
		machine.slots = _slots_controller
		_make_layer(129,"Reels").add_child(machine)
		machine.modulate.a = 0
		machine.create_tween().tween_property(machine,"modulate:a",1.0,.24)
		_inspect.hide()


func play_exit() -> void:
	_pastime.cancel()
	Foley.cue("close")
	_continue_button.disabled = true
	var tween := create_tween().set_parallel(true)
	for node in _shop_nodes:
		if not is_instance_valid(node):
			continue
		(
			tween
			. tween_property(node, "position", node.position + _entry_offset(node), 0.34)
			. set_trans(Tween.TRANS_CUBIC)
			. set_ease(Tween.EASE_IN)
		)
		tween.tween_property(node, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(
			Tween.EASE_IN
		)
	await tween.finished


func _entry_offset(node: Control) -> Vector2:
	if node.name == "SporeInk": return Vector2.ZERO
	if node.name == "ShopPanel" or node.name == "LeftSixSlotPanel":
		return Vector2(150.0, 0.0)
	if node.name == "ContinueButton":
		return Vector2(0.0, 110.0)
	if node.name == "TopLeftControlPlaceholder":
		return Vector2(-90.0, 0.0)
	if node.name == "ResetOffer" or (node.name.begins_with("ElementCard_") or node.name.begins_with("ModifierCard_")):
		return Vector2(120.0, 0.0)
	return Vector2(0.0, 42.0)


func _on_continue_pressed() -> void:
	if _interaction_locked() or not RunSession.shop_pending:
		return

	_busy = true
	if machine: machine.hide()
	_continue_button.disabled = true
	var effect := preload("res://shop/modifiers/Harvest.gd").new()
	_podium_grublet_layer.add_child(effect)
	await effect.play(RunSession.settle_shop(),_slots_controller,_totals)
	effect.queue_free()

	if _embedded:
		if _game != null and is_instance_valid(_game) and _game.has_method("close_shop_overlay"):
			_game.call("close_shop_overlay", self)
		else:
			push_error("Shop: embedded Game controller is missing.")
			_busy = false
			_continue_button.disabled = false
		return

	var err := get_tree().change_scene_to_file(gameplay_scene_path)
	if err != OK:
		push_error(
			(
				"Shop: не удалось открыть игровую сцену '%s': %s"
				% [gameplay_scene_path, error_string(err)]
			)
		)
		_busy = false
		_continue_button.disabled = false
		return

	RunSession.continue_from_shop()

var _inspect := preload("res://shop/Inspect.gd").new()
func _inspect_cursor() -> void:
	var pos := get_viewport().get_mouse_position()
	if not _interaction_locked() and _orbit_layer.visible and not LocaleManager._menu.visible:
		var factor := _get_scale_factor()
		var hit := _slots_controller.inspect_at(pos)
		if not hit.is_empty():
			var data := ElementInventory.find_element(hit.id) if hit.id != &"" else null
			_inspect.show_info(pos,factor,data,hit.tile._record if hit.has("tile") else {},hit.get("face",-1),false)
			return
		for i in _modifier_stock.size():
			var card := _modifier_cards[i]
			if card.visible and not _modifier_stock[i].is_empty() and card.get_global_rect().has_point(pos):
				_inspect.show_info(pos,factor,null,_modifier_stock[i],-1,true)
				return
		for i in _offered_elements.size():
			var card := _element_cards[i]
			if card.visible and _offered_elements[i] and card.get_global_rect().has_point(pos):
				_inspect.show_info(pos,factor,_offered_elements[i],{},-1,true)
				return
	_inspect.hide()

func _pause_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		LocaleManager.pause_game()

func _funds_changed(_n: int) -> void:
	_slots_controller._refresh_visuals()
	_refresh_reset_button_state()
	_refresh_all_element_cards()

func _hat_badge() -> void:
	var pic:=preload("res://family/Regalia.gd").badge(0,RunSession.family.wardrobe.get("head",0))
	wardrobe_button.get_node("Emblem").texture=pic

func _open_wardrobe(slot := -1) -> void:
	if _interaction_locked(): return
	_inspect.hide()
	wardrobe.open(slot)
