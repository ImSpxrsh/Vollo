extends AudioStreamPlayer

signal library_changed
signal playback_changed
signal import_started
signal import_completed(message: String)

const LIBRARY_DIR := "user://soundtrack"
const SETTINGS_PATH := "user://soundtrack.cfg"
const EXTENSIONS := ["mp3", "ogg", "wav"]
# The browser bridge and audio decoder both need copies of the file in memory.
const MAX_FILE_BYTES := 64 * 1024 * 1024
const BUILT_IN_TRACKS := [
	{"title": "Voll Background", "path": "res://assets/audio/voll_background.mp3"},
	{"title": "Lantern Run", "path": "res://assets/audio/lantern_run.mp3"},
	{"title": "After the Hills", "path": "res://assets/audio/after_the_hills.mp3"},
]
const GAMEPLAY_DIR := "res://assets/audio/don_toliver"
const GAMEPLAY_TRACKS := {
	"OCTANE": {
		"all_the_signs": "All The Signs (feat. Teezo Touchdown)",
		"atm": "ATM",
		"body": "Body",
		"call_back": "Call Back",
		"e85": "E85",
		"excavator": "Excavator",
		"gemstone": "Gemstone",
		"k9": "K9 (feat. SahBabii)",
		"long_way_to_calabasas": "Long Way To Calabasas",
		"opposite": "OPPOSITE",
		"pleasures_mine": "Pleasure’s Mine",
		"rendezvous": "Rendezvous (feat. Yeat)",
		"rosary": "Rosary (feat. Travis Scott)",
		"secondhand": "Secondhand (feat. Rema)",
		"sweet_home": "Sweet Home",
		"tiramisu": "Tiramisu",
		"tmu": "TMU",
		"tuition": "Tuition",
	},
	"NITROUS": {
		"vogue": "VOGUE (feat. Tame Impala & FKA Twigs)",
	},
}

var tracks: Array[Dictionary] = []
var current_track := -1
var _gameplay_music_started := false
var _gameplay_queue: Array[String] = []
var _shuffle_rng := RandomNumberGenerator.new()
var _browser_input: JavaScriptObject
var _browser_reader: JavaScriptObject
var _browser_changed: JavaScriptObject
var _browser_canceled: JavaScriptObject
var _browser_read: JavaScriptObject
var _browser_index := 0
var _imported: Array[String] = []
var _import_errors: Array[String] = []
var _importing := false
var _conversion_pid := -1
var _conversion_path := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bus = &"Music" if AudioServer.get_bus_index("Music") >= 0 else &"Master"
	volume_db = -7.9
	finished.connect(_on_finished)
	_refresh_library()
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK:
		var saved := _find_track(str(settings.get_value("playback", "track", "")))
		if saved >= 0 and play_track(saved, false):
			return
	_play_available(0, 1, false)

func play_track(index: int, remember := true) -> bool:
	if index < 0 or index >= tracks.size():
		return false
	if index == current_track and playing:
		stream_paused = false
		playback_changed.emit()
		return true
	var path := String(tracks[index].path)
	var audio := _load_audio(path)
	if audio == null:
		return false
	_gameplay_queue.erase(path)
	stream = audio
	stream_paused = false
	current_track = index
	play()
	if remember:
		_save_selection(path)
	playback_changed.emit()
	return true

func skip_track(step: int) -> void:
	if tracks.is_empty():
		return
	if tracks.size() == 1 and step < 0:
		seek(0.0)
		return
	if step > 0 and _gameplay_music_started and _play_next_gameplay_track(true):
		return
	_play_available(current_track + step, step, true)

func start_gameplay_music() -> void:
	if _gameplay_music_started:
		return
	_gameplay_music_started = true
	if not stream_paused:
		_play_next_gameplay_track()

func toggle_pause() -> void:
	if playing:
		stream_paused = not stream_paused
		playback_changed.emit()
	elif current_track >= 0:
		play_track(current_track)

func remove_current_track() -> Error:
	if current_track < 0 or not bool(tracks[current_track].local):
		return ERR_UNAUTHORIZED
	var path := String(tracks[current_track].path)
	var result := DirAccess.remove_absolute(path)
	if result != OK:
		return result
	stop()
	stream = null
	current_track = -1
	_refresh_library()
	_play_available(0, 1, true)
	library_changed.emit()
	return OK

func import_tracks(paths: PackedStringArray) -> void:
	if _importing:
		return
	_importing = true
	_imported.clear()
	_import_errors.clear()
	import_started.emit()
	for path in paths:
		var filename := path.get_file()
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			_import_errors.append("Could not open %s." % filename)
			continue
		if file.get_length() > MAX_FILE_BYTES:
			_import_errors.append(_file_size_error(filename))
			continue
		if filename.get_extension().to_lower() == "m4a":
			file.close()
			await _import_m4a(path)
			continue
		_import_track(filename, file.get_buffer(file.get_length()))
	_finish_import()

func _import_m4a(path: String) -> void:
	var filename := path.get_file()
	var ffmpeg := _find_ffmpeg()
	if ffmpeg.is_empty():
		_import_errors.append("Install FFmpeg to import %s." % filename)
		return
	_conversion_path = OS.get_temp_dir().path_join("vollo-%d-%d.mp3" % [OS.get_process_id(), Time.get_ticks_usec()])
	_conversion_pid = OS.create_process(ffmpeg, PackedStringArray([
		"-nostdin", "-loglevel", "error", "-n", "-protocol_whitelist", "file",
		"-f", "mov", "-i", ProjectSettings.globalize_path(path), "-map", "0:a:0",
		"-map_metadata", "-1", "-ac", "2", "-c:a", "libmp3lame", "-q:a", "4",
		"-fs", str(MAX_FILE_BYTES), _conversion_path,
	]))
	if _conversion_pid > 0:
		while OS.is_process_running(_conversion_pid):
			await get_tree().process_frame
	var file: FileAccess
	if _conversion_pid > 0 and OS.get_process_exit_code(_conversion_pid) == 0:
		file = FileAccess.open(_conversion_path, FileAccess.READ)
	if file == null:
		_import_errors.append("Could not read audio from %s." % filename)
	elif file.get_length() >= MAX_FILE_BYTES:
		_import_errors.append(_file_size_error(filename))
	else:
		_import_track(filename.get_basename() + ".mp3", file.get_buffer(file.get_length()))
	if file:
		file.close()
	_clear_conversion()

static func _find_ffmpeg() -> String:
	var windows := OS.has_feature("windows")
	var binary := "ffmpeg.exe" if windows else "ffmpeg"
	var dirs := OS.get_environment("PATH").split(";" if windows else ":", false)
	if OS.has_feature("macos"):
		dirs.append_array(PackedStringArray(["/opt/homebrew/bin", "/usr/local/bin"]))
	for dir in dirs:
		var path := dir.path_join(binary)
		if path.is_absolute_path() and FileAccess.file_exists(path):
			return path
	return ""

func _clear_conversion() -> void:
	if _conversion_pid > 0 and OS.is_process_running(_conversion_pid):
		OS.kill(_conversion_pid)
	if not _conversion_path.is_empty() and FileAccess.file_exists(_conversion_path):
		DirAccess.remove_absolute(_conversion_path)
	_conversion_pid = -1
	_conversion_path = ""

func _exit_tree() -> void:
	_clear_conversion()

func pick_browser_files() -> bool:
	if _browser_input != null:
		return true
	var document := JavaScriptBridge.get_interface("document")
	if document == null:
		return false
	if _browser_changed == null:
		_browser_changed = JavaScriptBridge.create_callback(_on_browser_files_changed)
		_browser_canceled = JavaScriptBridge.create_callback(_on_browser_files_canceled)
		_browser_read = JavaScriptBridge.create_callback(_on_browser_file_read)
	_browser_input = document.createElement("input")
	_browser_input.type = "file"
	_browser_input.accept = ".mp3,.ogg,.wav"
	_browser_input.multiple = true
	_browser_input.style.display = "none"
	_browser_input.onchange = _browser_changed
	_browser_input.oncancel = _browser_canceled
	document.body.appendChild(_browser_input)
	_browser_input.click()
	return true

func _on_browser_files_changed(_args: Array) -> void:
	_imported.clear()
	_import_errors.clear()
	_browser_index = 0
	_read_next_browser_file.call_deferred()

func _on_browser_files_canceled(_args: Array) -> void:
	_clear_browser_picker.call_deferred()

func _read_next_browser_file() -> void:
	var files: JavaScriptObject = _browser_input.files
	while _browser_index < int(files.length):
		var file: JavaScriptObject = files.item(_browser_index)
		if float(file.size) > MAX_FILE_BYTES:
			_import_errors.append(_file_size_error(String(file.name)))
			_browser_index += 1
			continue
		_browser_reader = JavaScriptBridge.create_object("FileReader")
		_browser_reader.onloadend = _browser_read
		_browser_reader.readAsArrayBuffer(file)
		return
	_clear_browser_picker()
	_finish_import()

func _on_browser_file_read(_args: Array) -> void:
	var files: JavaScriptObject = _browser_input.files
	var file: JavaScriptObject = files.item(_browser_index)
	var filename := String(file.name)
	var buffer: Variant = _browser_reader.result
	if buffer is JavaScriptObject and JavaScriptBridge.is_js_buffer(buffer):
		_import_track(filename, JavaScriptBridge.js_buffer_to_packed_byte_array(buffer))
	else:
		_import_errors.append("Could not open %s." % filename)
	_browser_index += 1
	_read_next_browser_file.call_deferred()

func _clear_browser_picker() -> void:
	_browser_input.remove()
	_browser_input = null
	_browser_reader = null

func _import_track(filename: String, bytes: PackedByteArray) -> void:
	filename = filename.get_file().validate_filename()
	var extension := filename.get_extension().to_lower()
	if not EXTENSIONS.has(extension):
		_import_errors.append("Unsupported format for %s." % filename)
		return
	var audio := _decode(extension, bytes)
	if audio == null or audio.get_length() <= 0.0:
		_import_errors.append("Could not read audio from %s." % filename)
		return
	if DirAccess.make_dir_recursive_absolute(LIBRARY_DIR) != OK:
		_import_errors.append("Could not open your local soundtrack library.")
		return
	var stem := filename.get_basename()
	var path := LIBRARY_DIR.path_join("%s.%s" % [stem, extension])
	if FileAccess.file_exists(path):
		_import_errors.append("%s is already in your soundtrack." % filename)
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_import_errors.append("Could not save %s." % filename)
		return
	file.store_buffer(bytes)
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(path)
		_import_errors.append("Could not save %s." % filename)
		return
	_imported.append(path)

func _finish_import() -> void:
	var message := ""
	if not _imported.is_empty():
		_refresh_library()
		play_track(_find_track(_imported[0]))
		library_changed.emit()
		message = "Added %d track%s." % [_imported.size(), "" if _imported.size() == 1 else "s"]
	if not _import_errors.is_empty():
		if not message.is_empty():
			message += " "
		message += _import_errors[0]
		if _import_errors.size() > 1:
			message += " %d other files skipped." % (_import_errors.size() - 1)
	_importing = false
	import_completed.emit(message)

func _refresh_library() -> void:
	var previous_path := String(tracks[current_track].path) if current_track >= 0 else ""
	tracks.clear()
	for track: Dictionary in BUILT_IN_TRACKS:
		if ResourceLoader.exists(String(track.path)):
			tracks.append({"path": track.path, "title": track.title, "local": false})
	for album: String in GAMEPLAY_TRACKS:
		for filename: String in GAMEPLAY_TRACKS[album]:
			var path := GAMEPLAY_DIR.path_join(filename + ".mp3")
			if ResourceLoader.exists(path):
				tracks.append({
					"path": path,
					"title": GAMEPLAY_TRACKS[album][filename],
					"album": album,
					"local": false,
				})
	if DirAccess.dir_exists_absolute(LIBRARY_DIR):
		for filename in DirAccess.get_files_at(LIBRARY_DIR):
			if EXTENSIONS.has(filename.get_extension().to_lower()):
				tracks.append({"path": LIBRARY_DIR.path_join(filename), "title": filename.get_basename(), "local": true})
	current_track = _find_track(previous_path)

func _find_track(path: String) -> int:
	for index in tracks.size():
		if String(tracks[index].path) == path:
			return index
	return -1

func _play_available(first: int, step: int, remember: bool) -> void:
	for offset in tracks.size():
		if play_track(posmod(first + offset * step, tracks.size()), remember):
			return

func _on_finished() -> void:
	if not _gameplay_music_started or not _play_next_gameplay_track():
		_play_available(current_track + 1, 1, false)

func _play_next_gameplay_track(remember := false) -> bool:
	if _gameplay_queue.is_empty():
		for track: Dictionary in tracks:
			if track.has("album"):
				_gameplay_queue.append(track.path)
		# Draw from the end of a shuffled queue, avoiding a repeat when it refills.
		for index in range(_gameplay_queue.size() - 1, 0, -1):
			var other := _shuffle_rng.randi_range(0, index)
			var path := _gameplay_queue[other]
			_gameplay_queue[other] = _gameplay_queue[index]
			_gameplay_queue[index] = path
		if _gameplay_queue.size() > 1 and _find_track(_gameplay_queue.back()) == current_track:
			var last := _gameplay_queue.size() - 1
			var first := _gameplay_queue[0]
			_gameplay_queue[0] = _gameplay_queue[last]
			_gameplay_queue[last] = first
	while not _gameplay_queue.is_empty():
		var path: String = _gameplay_queue.pop_back()
		if play_track(_find_track(path), remember):
			return true
	return false

func _save_selection(path: String) -> void:
	var settings := ConfigFile.new()
	settings.set_value("playback", "track", path)
	settings.save(SETTINGS_PATH)

static func _file_size_error(filename: String) -> String:
	return "%s exceeds the 64 MB limit." % filename

static func _load_audio(path: String) -> AudioStream:
	if path.begins_with("user://"):
		return _decode(path.get_extension(), FileAccess.get_file_as_bytes(path))
	var audio := load(path) as AudioStreamMP3
	if audio and audio.loop:
		audio = audio.duplicate() as AudioStreamMP3
		audio.loop = false
	return audio

static func _decode(extension: String, bytes: PackedByteArray) -> AudioStream:
	if bytes.is_empty():
		return null
	match extension:
		"mp3":
			return AudioStreamMP3.load_from_buffer(bytes)
		"ogg":
			return AudioStreamOggVorbis.load_from_buffer(bytes)
		"wav":
			return AudioStreamWAV.load_from_buffer(bytes)
	return null
