extends Control

## Browse and play maps other players published from the MAP BUILDER.

signal closed

const C_PANEL := Color(0.2, 0.11, 0.05, 0.96)
const C_ROW := Color(0.29, 0.17, 0.08, 1.0)
const C_GOLD := Color("FFD166")

var _list: VBoxContainer
var _message: Label
var _sort := "new"
var _sort_buttons := {}
var _busy := false
var _refresh_id := 0
var _upload_feedback: Label
var _upload_dialog: FileDialog
var _browser_input: JavaScriptObject
var _browser_reader: JavaScriptObject
var _browser_change: JavaScriptObject
var _browser_cancel: JavaScriptObject
var _browser_load: JavaScriptObject

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	refresh()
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
	_clear_browser_picker()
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
	panel.offset_top = -320
	panel.offset_right = 440
	panel.offset_bottom = 320
	panel.add_theme_stylebox_override("panel", _box(C_PANEL, C_GOLD.darkened(0.35), 4, 22, 22))
	add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	panel.add_child(root)
	root.add_child(_label("COMMUNITY MAPS", 38, C_GOLD))
	root.add_child(_label("Play maps made by other players, or upload a JSON map to edit and publish it.", 15, WorldConst.C_DIM))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)
	for s: String in ["new", "popular"]:
		var b := Button.new()
		b.name = "Sort_" + s
		b.text = "NEWEST" if s == "new" else "MOST PLAYED"
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(150, 38)
		b.pressed.connect(func() -> void:
			_sort = s
			AudioManager.play("click")
			refresh())
		tabs.add_child(b)
		_sort_buttons[s] = b
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(spacer)
	var upload := Button.new()
	upload.name = "UploadMap"
	upload.text = "UPLOAD MAP"
	upload.custom_minimum_size = Vector2(150, 38)
	upload.pressed.connect(_choose_upload)
	tabs.add_child(upload)
	_upload_feedback = _label("", 15, WorldConst.C_TEXT)
	_upload_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_upload_feedback.hide()
	root.add_child(_upload_feedback)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	_message = _label("", 18, WorldConst.C_DIM)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_message)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(footer)
	var back := Button.new()
	back.name = "BackButton"
	back.text = "BACK"
	back.custom_minimum_size = Vector2(160, 46)
	back.pressed.connect(close)
	footer.add_child(back)

func _choose_upload() -> void:
	if _busy:
		return
	AudioManager.play("click")
	_upload_feedback.hide()
	if OS.has_feature("web"):
		_clear_browser_picker()
		var document := JavaScriptBridge.get_interface("document")
		_browser_input = document.createElement("input")
		_browser_input.type = "file"
		_browser_input.accept = ".json,application/json"
		_browser_input.style.display = "none"
		_browser_change = JavaScriptBridge.create_callback(_on_browser_file)
		_browser_cancel = JavaScriptBridge.create_callback(func(_args: Array) -> void: _clear_browser_picker())
		_browser_input.onchange = _browser_change
		_browser_input.oncancel = _browser_cancel
		document.body.appendChild(_browser_input)
		_browser_input.click()
		return
	if _upload_dialog == null:
		_upload_dialog = FileDialog.new()
		_upload_dialog.title = "Open a Vollo map"
		_upload_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_upload_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_upload_dialog.use_native_dialog = true
		_upload_dialog.filters = PackedStringArray(["*.json ; Vollo map"])
		_upload_dialog.file_selected.connect(_on_local_file)
		add_child(_upload_dialog)
	_upload_dialog.popup_centered(Vector2i(700, 490))

func _on_local_file(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_upload_error("Couldn't read that map file.")
		return
	if file.get_length() > MapStore.MAX_UPLOAD_BYTES:
		_upload_error("Choose a JSON map under 160 KB.")
		return
	_open_uploaded_map(file.get_as_text())

func _on_browser_file(_args: Array) -> void:
	if int(_browser_input.files.length) == 0:
		_clear_browser_picker()
		return
	var file: JavaScriptObject = _browser_input.files[0]
	if int(file.size) > MapStore.MAX_UPLOAD_BYTES:
		_clear_browser_picker()
		_upload_error("Choose a JSON map under 160 KB.")
		return
	_browser_reader = JavaScriptBridge.create_object("FileReader")
	_browser_load = JavaScriptBridge.create_callback(_on_browser_read)
	_browser_reader.onloadend = _browser_load
	_browser_reader.readAsText(file)

func _on_browser_read(_args: Array) -> void:
	var source: Variant = _browser_reader.result
	_clear_browser_picker()
	if source is String:
		_open_uploaded_map(source)
	else:
		_upload_error("Couldn't read that map file.")

func _clear_browser_picker() -> void:
	if _browser_input:
		_browser_input.onchange = null
		_browser_input.oncancel = null
		_browser_input.remove()
	if _browser_reader:
		_browser_reader.onloadend = null
	_browser_input = null
	_browser_reader = null
	_browser_change = null
	_browser_cancel = null
	_browser_load = null

func _exit_tree() -> void:
	_clear_browser_picker()

func _open_uploaded_map(source: String) -> void:
	if not visible or _busy:
		return
	var result := MapStore.parse_upload(source)
	if result.has("error"):
		_upload_error(result.error)
		return
	_busy = true
	AudioManager.play("go")
	GameManager.open_builder(result.map)

func _upload_error(message: String) -> void:
	AudioManager.play("deny")
	_upload_feedback.text = message
	_upload_feedback.show()

func refresh() -> void:
	_refresh_id += 1
	var request_id := _refresh_id
	for s: String in _sort_buttons:
		(_sort_buttons[s] as Button).set_pressed_no_signal(s == _sort)
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	if not Leaderboard.is_configured():
		_show_message("Community maps need the online server, which isn't set up in this build.")
		return
	_show_message("Loading maps...")
	var res: Dictionary = await Leaderboard.list_maps(_sort)
	if not is_inside_tree() or request_id != _refresh_id:
		return
	if not res.ok:
		var err := String(res.get("error", "unknown error"))
		if err.contains("404"):
			err = "community maps aren't switched on on the server yet."
		_show_message("Couldn't load community maps: %s" % err)
		return
	var rows: Array = res.data if typeof(res.data) == TYPE_ARRAY else []
	if rows.is_empty():
		_show_message("No maps published yet. Be the first: open the MAP BUILDER and press PUBLISH.")
		return
	_show_message("")
	for row: Variant in rows:
		if typeof(row) == TYPE_DICTIONARY:
			_list.add_child(_make_row(row))

func _show_message(text: String) -> void:
	_message.text = text
	_message.visible = not text.is_empty()

func _make_row(data: Dictionary) -> Control:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _box(C_ROW, Color(0, 0, 0, 0.5), 2, 14, 10))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	row.add_child(h)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(text)
	var map_name := String(data.get("name", "Map"))
	var author := String(data.get("author", "?"))
	text.add_child(_label(map_name.to_upper(), 20, WorldConst.C_TEXT))
	var plays := int(data.get("plays", 0))
	text.add_child(_label("by %s   ·   %d objects   ·   %d %s" % [author, int(data.get("object_count", 0)), plays, "play" if plays == 1 else "plays"], 14, WorldConst.C_DIM))
	var map_id := String(data.get("id", ""))
	var play := Button.new()
	play.name = "Play"
	play.text = "PLAY"
	play.custom_minimum_size = Vector2(120, 44)
	play.theme_type_variation = &"BBPrimaryButton"
	play.pressed.connect(func() -> void: _play(map_id))
	h.add_child(play)
	if Leaderboard.is_logged_in() and author.to_lower() == Leaderboard.username.to_lower():
		var del := Button.new()
		del.name = "Delete"
		del.text = "DELETE"
		del.custom_minimum_size = Vector2(110, 44)
		del.pressed.connect(func() -> void: _delete(map_id))
		h.add_child(del)
	return row

func _play(map_id: String) -> void:
	if _busy:
		return
	_busy = true
	_show_message("Downloading map...")
	var res: Dictionary = await Leaderboard.get_map(map_id)
	_busy = false
	if not is_inside_tree():
		return
	if not res.ok or (res.get("map", {}).get("objects", []) as Array).is_empty():
		AudioManager.play("deny")
		_show_message("Couldn't open that map: %s" % String(res.get("error", "it's empty")))
		return
	AudioManager.play("go")
	GameManager.play_map(res.map)

func _delete(map_id: String) -> void:
	if _busy:
		return
	_busy = true
	var res: Dictionary = await Leaderboard.delete_map(map_id)
	_busy = false
	if not is_inside_tree():
		return
	AudioManager.play("expire" if res.ok else "deny")
	refresh()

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
