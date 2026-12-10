extends MarginContainer

@onready var _list: ItemList = %Playlist
@onready var _track_name: Label = %TrackName
@onready var _status: Label = %Status
@onready var _pause: Button = %Pause
@onready var _previous: Button = %Previous
@onready var _next: Button = %Next
@onready var _remove: Button = %Remove
@onready var _file_dialog: FileDialog = %ChooseMusic
@onready var _add_files: Button = %AddFiles

func _ready() -> void:
	var soundtrack := AudioManager.soundtrack
	soundtrack.library_changed.connect(_refresh_library)
	soundtrack.playback_changed.connect(_refresh_playback)
	soundtrack.import_started.connect(_on_import_started)
	soundtrack.import_completed.connect(_on_import_completed)
	_list.item_selected.connect(_play_track)
	_pause.pressed.connect(soundtrack.toggle_pause)
	_previous.pressed.connect(soundtrack.skip_track.bind(-1))
	_next.pressed.connect(soundtrack.skip_track.bind(1))
	_add_files.pressed.connect(_choose_files)
	_remove.pressed.connect(_remove_track)
	_file_dialog.files_selected.connect(soundtrack.import_tracks)
	if not OS.has_feature("web"):
		_file_dialog.filters = PackedStringArray(["*.m4a, *.mp3, *.ogg, *.wav ; Audio files"])
		$Layout/Formats.text = "Add MP3, Ogg Vorbis, WAV, or M4A (requires FFmpeg)."
	_refresh_library()

func _refresh_library() -> void:
	_list.clear()
	for track: Dictionary in AudioManager.soundtrack.tracks:
		var index := _list.add_item(String(track.title))
		var source := "Imported music" if bool(track.local) else "Vollo soundtrack"
		if track.has("album"):
			source = "Don Toliver · %s" % String(track.album)
		_list.set_item_tooltip(index, source)
	_refresh_playback()

func _refresh_playback() -> void:
	var soundtrack := AudioManager.soundtrack
	var index := soundtrack.current_track
	var has_track := index >= 0
	_pause.disabled = not has_track
	_previous.disabled = soundtrack.tracks.size() < 2
	_next.disabled = soundtrack.tracks.size() < 2
	_remove.disabled = not has_track or not bool(soundtrack.tracks[index].local)
	if has_track:
		var action := "Playing" if soundtrack.playing and not soundtrack.stream_paused else "Paused"
		_track_name.text = "%s  ·  %s" % [action, String(soundtrack.tracks[index].title)]
		_pause.text = "Resume" if soundtrack.stream_paused else "Pause"
		if index < _list.item_count:
			_list.select(index)
			_list.ensure_current_is_visible()
	else:
		_track_name.text = "No music available."

func _play_track(index: int) -> void:
	if AudioManager.soundtrack.play_track(index):
		_status.text = ""
	else:
		_status.text = "This track could not be played."
		_refresh_playback()

func _choose_files() -> void:
	_status.text = ""
	if OS.has_feature("web"):
		if not AudioManager.soundtrack.pick_browser_files():
			_status.text = "The file picker is unavailable in this browser."
	else:
		_file_dialog.popup_centered_ratio(0.72)

func _on_import_completed(message: String) -> void:
	_add_files.disabled = false
	_status.text = message

func _on_import_started() -> void:
	_add_files.disabled = true
	_status.text = "Adding music…"

func _remove_track() -> void:
	var result := AudioManager.soundtrack.remove_current_track()
	_status.text = "Removed from your soundtrack." if result == OK else "Could not remove this track."
