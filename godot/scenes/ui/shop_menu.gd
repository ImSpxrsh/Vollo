extends Control

signal closed

const C_PANEL := Color(0.2, 0.11, 0.05, 0.96)
const C_ROW := Color(0.29, 0.17, 0.08, 1.0)
const C_GOLD := Color("FFD166")
const PALETTE := {
	"Honey": Color("FFD166"), "Peach": Color("FF966A"), "Rose": Color("FF87AC"),
	"Lavender": Color("BA9CFF"), "Glacier": Color("79CFFF"), "Mint": Color("79E6AB"),
}

var _balance: Label
var _rows := {}
var _paint_toggle: CheckButton
var _picker: ColorPickerButton
var _preview_ball: TextureRect
var _preview_trail: Line2D
var _preview_caption: Label
var _preview_field: Panel
var _trails: OptionButton
var _buy_paint: Button
var _buy_trail: Button
var _apply: Button
var _wardrobe: VBoxContainer
var _upgrades: ScrollContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	SaveManager.settings_changed.connect(_refresh)
	_refresh()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	if not visible:
		return
	AudioManager.play("click")
	closed.emit()
	hide()
	if get_signal_connection_list("hidden").is_empty():
		queue_free()

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -440
	panel.offset_top = -328
	panel.offset_right = 440
	panel.offset_bottom = 328
	panel.add_theme_stylebox_override("panel", _box(C_PANEL, C_GOLD.darkened(0.35), 4, 22, 22))
	add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	panel.add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	titles.add_child(_label("SHOP", 38, C_GOLD))
	titles.add_child(_label("Spend coins on permanent upgrades and cosmetics.", 16, WorldConst.C_DIM))
	var wallet := HBoxContainer.new()
	wallet.add_theme_constant_override("separation", 8)
	header.add_child(wallet)
	var coin := TextureRect.new()
	coin.texture = UiArt.load_texture(UiArt.COIN)
	coin.custom_minimum_size = Vector2(36, 36)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wallet.add_child(coin)
	_balance = _label("", 26, WorldConst.C_TEXT)
	_balance.name = "Balance"
	_balance.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wallet.add_child(_balance)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)
	var tab_group := ButtonGroup.new()
	var upgrades_tab := _tab(tabs, "UPGRADES", tab_group, false)
	_tab(tabs, "WARDROBE", tab_group, true)
	upgrades_tab.button_pressed = true

	_upgrades = ScrollContainer.new()
	_upgrades.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_upgrades.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_upgrades)
	var list := VBoxContainer.new()
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	_upgrades.add_child(list)
	for u: Dictionary in SaveManager.UPGRADES:
		list.add_child(_make_row(u))
	_build_wardrobe(root)
	_wardrobe.hide()

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(footer)
	var back := Button.new()
	back.name = "BackButton"
	back.text = "BACK"
	back.custom_minimum_size = Vector2(160, 46)
	back.pressed.connect(close)
	footer.add_child(back)
	upgrades_tab.grab_focus.call_deferred()

func _tab(parent: HBoxContainer, title: String, group: ButtonGroup, wardrobe: bool) -> Button:
	var button := Button.new()
	button.text = title
	button.toggle_mode = true
	button.button_group = group
	button.pressed.connect(_switch_tab.bind(wardrobe))
	parent.add_child(button)
	return button

func _switch_tab(show_wardrobe: bool) -> void:
	AudioManager.play("click")
	_wardrobe.visible = show_wardrobe
	_upgrades.visible = not show_wardrobe

func _build_wardrobe(root: VBoxContainer) -> void:
	var saved := SaveManager.equipped_skin()
	_wardrobe = VBoxContainer.new()
	_wardrobe.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wardrobe.add_theme_constant_override("separation", 12)
	root.add_child(_wardrobe)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wardrobe.add_child(columns)
	_build_preview(columns)

	var options := VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_theme_constant_override("separation", 10)
	columns.add_child(options)
	options.add_child(_label("BODY PAINT", 21, C_GOLD))
	_paint_toggle = CheckButton.new()
	_paint_toggle.text = "Use custom paint"
	_paint_toggle.button_pressed = not String(saved.paint).is_empty()
	_paint_toggle.toggled.connect(_refresh_wardrobe.unbind(1))
	options.add_child(_paint_toggle)
	var colors := HBoxContainer.new()
	colors.add_theme_constant_override("separation", 6)
	options.add_child(colors)
	for swatch_name: String in PALETTE:
		var color: Color = PALETTE[swatch_name]
		var swatch := Button.new()
		swatch.custom_minimum_size = Vector2(34, 36)
		swatch.tooltip_text = swatch_name
		swatch.accessibility_name = swatch_name + " paint"
		swatch.add_theme_stylebox_override("normal", _box(color, C_PANEL, 2, 6, 0))
		swatch.add_theme_stylebox_override("hover", _box(color, Color.WHITE, 2, 6, 0))
		swatch.add_theme_stylebox_override("pressed", _box(color.darkened(0.18), Color.WHITE, 2, 6, 0))
		swatch.pressed.connect(_pick_swatch.bind(color))
		colors.add_child(swatch)
	_picker = ColorPickerButton.new()
	_picker.text = "CUSTOM"
	_picker.edit_alpha = false
	_picker.color = Color.from_string(String(saved.paint), SaveManager.get_variety_color())
	_picker.color_changed.connect(_pick_swatch)
	colors.add_child(_picker)
	_buy_paint = Button.new()
	_buy_paint.pressed.connect(_on_buy.bind(String(VollSkin.PAINT_KIT.id)))
	options.add_child(_buy_paint)

	options.add_child(HSeparator.new())
	options.add_child(_label("TRAIL", 21, C_GOLD))
	var trail_row := HBoxContainer.new()
	trail_row.add_theme_constant_override("separation", 8)
	options.add_child(trail_row)
	_trails = OptionButton.new()
	_trails.accessibility_name = "Voll trail"
	_trails.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trail_row.add_child(_trails)
	for entry: Dictionary in VollSkin.TRAILS:
		_trails.add_item(String(entry.name))
		var index := _trails.item_count - 1
		_trails.set_item_metadata(index, entry.id)
		if entry.id == saved.trail:
			_trails.select(index)
	_trails.item_selected.connect(_refresh_wardrobe.unbind(1))
	_buy_trail = Button.new()
	_buy_trail.pressed.connect(func() -> void: _on_buy(_selected_trail()))
	trail_row.add_child(_buy_trail)
	_apply = Button.new()
	_apply.text = "EQUIP LOOK"
	_apply.size_flags_horizontal = Control.SIZE_SHRINK_END
	_apply.pressed.connect(_equip_look)
	_wardrobe.add_child(_apply)

func _build_preview(columns: HBoxContainer) -> void:
	var shell := PanelContainer.new()
	shell.custom_minimum_size.x = 280.0
	shell.add_theme_stylebox_override("panel", _box(Color("251810"), C_ROW.lightened(0.10), 2, 14, 14))
	columns.add_child(shell)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	shell.add_child(layout)
	var heading := _label("VOLL PREVIEW", 18, C_GOLD)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(heading)
	_preview_field = Panel.new()
	_preview_field.custom_minimum_size.y = 176.0
	_preview_field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_field.add_theme_stylebox_override("panel", _box(Color("35231B"), Color("583720"), 2, 10, 0))
	layout.add_child(_preview_field)
	_preview_trail = Line2D.new()
	_preview_field.add_child(_preview_trail)
	_preview_ball = TextureRect.new()
	_preview_ball.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_ball.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_ball.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_ball.size = Vector2(112, 112)
	_preview_field.add_child(_preview_ball)
	_preview_field.resized.connect(_position_preview)
	_preview_caption = _label("", 15, WorldConst.C_DIM)
	_preview_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(_preview_caption)

func _position_preview() -> void:
	var center := _preview_field.size * Vector2(0.66, 0.5)
	_preview_ball.position = center - _preview_ball.size * 0.5
	_preview_trail.points = PackedVector2Array([center + Vector2(-136, 25), center + Vector2(-91, 20), center + Vector2(-51, 0), center])

func _pick_swatch(color: Color) -> void:
	if _picker.color != color:
		_picker.color = color
	_paint_toggle.set_pressed_no_signal(true)
	_refresh_wardrobe()

func _selected_trail() -> String:
	return String(_trails.get_item_metadata(_trails.selected))

func _draft_look() -> Dictionary:
	var paint := _picker.color.to_html(false) if _paint_toggle.button_pressed else ""
	return {"paint": paint, "trail": _selected_trail()}

func _refresh_wardrobe() -> void:
	var look := _draft_look()
	var variety := SaveManager.selected_variety
	_preview_ball.texture = UiArt.load_texture(VollSkin.texture_path(variety, look))
	_preview_ball.self_modulate = VollSkin.tint(look)
	VollSkin.style_trail(_preview_trail, look, VollSkin.body_color(SaveManager.get_variety_color(variety), look))
	_preview_trail.width = 14.0
	var paint_id := String(VollSkin.PAINT_KIT.id)
	var paint_owned := SaveManager.has_upgrade(paint_id)
	_buy_paint.text = "PAINT KIT OWNED" if paint_owned else "UNLOCK PAINT KIT  ·  %d" % int(VollSkin.PAINT_KIT.cost)
	_buy_paint.disabled = not SaveManager.can_buy(paint_id)
	var trail_info := VollSkin.trail_info(look.trail)
	var trail_cost := int(trail_info.cost)
	var trail_owned := trail_cost == 0 or SaveManager.has_upgrade(look.trail)
	_buy_trail.visible = trail_cost > 0
	_buy_trail.text = "OWNED" if trail_owned else "UNLOCK  ·  %d" % trail_cost
	_buy_trail.disabled = not SaveManager.can_buy(look.trail)
	var locked := (not String(look.paint).is_empty() and not paint_owned) or not trail_owned
	var equipped := look == SaveManager.equipped_skin()
	_apply.disabled = locked or equipped
	if equipped:
		_preview_caption.text = "EQUIPPED"
	elif locked:
		_preview_caption.text = "UNLOCK TO EQUIP"
	else:
		_preview_caption.text = "UNSAVED LOOK"

func _equip_look() -> void:
	if SaveManager.equip_skin(_draft_look()):
		AudioManager.play("pickup")
	else:
		AudioManager.play("deny")
	_refresh_wardrobe()

func _make_row(u: Dictionary) -> Control:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _box(C_ROW, Color(0, 0, 0, 0.5), 2, 14, 10))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	row.add_child(h)
	var icon := TextureRect.new()
	icon.texture = UiArt.load_texture(String(u.icon))
	icon.custom_minimum_size = Vector2(56, 56)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(text)
	text.add_child(_label(String(u.name).to_upper(), 20, WorldConst.C_TEXT))
	text.add_child(_label(String(u.desc), 15, WorldConst.C_DIM))
	var buy := Button.new()
	buy.name = "Buy_" + String(u.id)
	buy.custom_minimum_size = Vector2(170, 48)
	buy.pressed.connect(_on_buy.bind(String(u.id)))
	h.add_child(buy)
	_rows[String(u.id)] = buy
	return row

func _refresh() -> void:
	_balance.text = "%d" % SaveManager.coin_balance()
	for id: String in _rows:
		var buy: Button = _rows[id]
		var cost := int(SaveManager.get_upgrade(id).cost)
		if SaveManager.has_upgrade(id):
			buy.text = "OWNED"
			buy.disabled = true
		else:
			buy.text = "BUY  ·  %d" % cost
			buy.disabled = not SaveManager.can_buy(id)
	_refresh_wardrobe()

func _on_buy(upgrade_id: String) -> void:
	if SaveManager.buy_upgrade(upgrade_id):
		AudioManager.play("buy")
	else:
		AudioManager.play("deny")
		_refresh()

func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l

func _box(bg: Color, border: Color, border_width: int, radius: int, margin: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(border_width)
	b.set_corner_radius_all(radius)
	b.set_content_margin_all(margin)
	return b
