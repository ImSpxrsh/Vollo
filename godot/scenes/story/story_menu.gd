extends Control

const BACKDROPS := [
	preload("res://assets/background_mountain_farm.png"),
	preload("res://assets/background_forest_cottage.png"),
	preload("res://assets/background_pixel_farm.png"),
	preload("res://assets/background_forest_path.png"),
]
const C_CREAM := Color("FFF0CF")
const C_GOLD := Color("FFD166")
const C_DIM := Color("D6AC77")

var _selected := 0
var _starting := false
var _buttons: Array[Button] = []
var _progress: Label
var _picture: TextureRect
var _title: Label
var _opening: Label
var _hint: Label
var _reward: Label
var _play: Button

func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.04, 0.02, 0.76)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 904.0
	panel.add_theme_stylebox_override("panel", _box(Color("302014"), Color("A3713A"), 22.0))
	center.add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	panel.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var heading := _label(StoryCampaign.TITLE, 42, C_GOLD)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	_progress = _label("", 16, C_DIM)
	header.add_child(_progress)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	root.add_child(body)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 246.0
	list.add_theme_constant_override("separation", 10)
	body.add_child(list)
	var group := ButtonGroup.new()
	for i in StoryCampaign.CHAPTERS.size():
		var button := Button.new()
		button.custom_minimum_size.y = 56.0
		button.toggle_mode = true
		button.button_group = group
		button.pressed.connect(_select.bind(i))
		list.add_child(button)
		_buttons.append(button)
	var details := PanelContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_stylebox_override("panel", _box(Color("211B16"), Color("60462C"), 14.0))
	body.add_child(details)
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 8)
	details.add_child(card)
	_picture = TextureRect.new()
	_picture.custom_minimum_size.y = 172.0
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_picture)
	_title = _label("", 25, C_CREAM)
	card.add_child(_title)
	_opening = _label("", 19, C_CREAM, true)
	_opening.custom_minimum_size.y = 50.0
	card.add_child(_opening)
	_hint = _label("", 16, C_DIM, true)
	_hint.custom_minimum_size.y = 42.0
	card.add_child(_hint)
	_reward = _label("", 16, C_GOLD)
	card.add_child(_reward)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 12)
	root.add_child(footer)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(118, 48)
	back.pressed.connect(_close)
	footer.add_child(back)
	_play = Button.new()
	_play.theme_type_variation = &"BBPrimaryButton"
	_play.custom_minimum_size = Vector2(194, 48)
	_play.pressed.connect(_play_chapter)
	footer.add_child(_play)
	_selected = mini(SaveManager.story_completed(), StoryCampaign.CHAPTERS.size() - 1)
	_refresh()
	_play.grab_focus()
	SaveManager.settings_changed.connect(_refresh)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()

func _select(chapter: int) -> void:
	if _starting:
		return
	AudioManager.play("click")
	_selected = chapter
	_refresh()

func _refresh() -> void:
	var completed := SaveManager.story_completed()
	_progress.text = "%d / %d chapters cleared" % [completed, StoryCampaign.CHAPTERS.size()]
	for i in _buttons.size():
		var button := _buttons[i]
		button.set_pressed_no_signal(i == _selected)
		button.disabled = _starting or i > completed
		button.text = "%d. %s%s" % [i + 1, StoryCampaign.CHAPTERS[i].name, "  ✓" if i < completed else ""]
		button.tooltip_text = "Clear the previous chapter to unlock" if i > completed else ""
	var entry: Dictionary = StoryCampaign.CHAPTERS[_selected]
	var replay := _selected < completed
	_picture.texture = BACKDROPS[_selected]
	_title.text = String(entry.name)
	_opening.text = String(entry.opening)
	_hint.text = String(entry.hint)
	_reward.text = "First clear reward claimed" if replay else "First clear reward  ·  %d coins" % int(entry.reward)
	_play.text = "REPLAY CHAPTER" if replay else "START CHAPTER"
	_play.disabled = _starting or _selected > completed

func _play_chapter() -> void:
	if _starting or _selected > SaveManager.story_completed():
		return
	_starting = true
	_refresh()
	AudioManager.play("go")
	GameManager.play_story(_selected)

func _close() -> void:
	if not _starting:
		AudioManager.play("click")
		hide()

func _label(value: String, font_size: int, color: Color, wrap := false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _box(fill: Color, stroke: Color, margin: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = stroke
	box.set_border_width_all(2)
	box.set_corner_radius_all(16)
	box.set_content_margin_all(margin)
	return box
