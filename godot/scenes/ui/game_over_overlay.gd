extends CanvasLayer

const INPUT_GRACE := 0.22

@onready var root: Control = $Root
@onready var dim: ColorRect = $Root/Dim
@onready var panel: PanelContainer = %Panel
@onready var header_label: Label = %HeaderLabel
@onready var verdict_label: Label = %VerdictLabel
@onready var distance_label: Label = %DistanceLabel
@onready var dead_icon: TextureRect = %DeadIcon
@onready var new_best_badge: PanelContainer = %NewBestBadge
@onready var best_value: Label = %BestValue
@onready var bounces_value: Label = %BouncesValue
@onready var stars_label: Label = %StarsLabel
@onready var bounce_back_button: Button = %BounceBackButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var hint_label: Label = %HintLabel
@onready var space_cap: TextureRect = %SpaceCap

var shown := false
var last_distance := 0
var last_best := 0
var last_new_best := false
var last_bounces := 0
var _since_shown := 0.0
var _leaving := false
var _badge_tween: Tween
var _awards_label: Label
var _progress_label: Label
var _online_label: Label
var _replay_button: Button
var _race_button: Button
var _header_art: Control
var _best_before_run := 0
var _hint_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	GameManager.run_over.connect(_on_run_over)
	GameManager.state_changed.connect(_on_state_changed)
	bounce_back_button.pressed.connect(restart)
	main_menu_button.pressed.connect(go_to_menu)
	var skin := SaveManager.equipped_skin()
	var dead := UiArt.load_texture(VollSkin.texture_path(SaveManager.selected_variety, skin, true))
	dead_icon.texture = dead
	dead_icon.self_modulate = VollSkin.tint(skin)
	dead_icon.visible = dead != null
	var cap := UiArt.load_texture(UiArt.KEYCAP_SPACE)
	space_cap.texture = cap
	space_cap.visible = cap != null
	header_label.text = "OUT OF BOUNCE!"
	_style_header()
	_awards_label = Label.new()
	_awards_label.name = "AwardsLabel"
	_awards_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_awards_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_awards_label.add_theme_font_size_override("font_size", 15)
	_awards_label.add_theme_color_override("font_color", Color("8A3B12"))
	_awards_label.visible = false
	stars_label.add_sibling(_awards_label)
	_progress_label = _small_label("ProgressLabel", Color("8A3B12"))
	_awards_label.add_sibling(_progress_label)
	_online_label = _small_label("OnlineLabel", Color("B5651D"))
	_progress_label.add_sibling(_online_label)
	Leaderboard.score_posted.connect(_on_score_posted)
	_replay_button = Button.new()
	_replay_button.name = "ReplayButton"
	_replay_button.text = "Watch Replay"
	_replay_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_replay_button.theme_type_variation = &"BBGhostButton"
	_replay_button.pressed.connect(watch_replay)
	var replay_row := HBoxContainer.new()
	replay_row.name = "ReplayRow"
	replay_row.alignment = BoxContainer.ALIGNMENT_CENTER
	replay_row.add_theme_constant_override("separation", 12)
	main_menu_button.add_sibling(replay_row)
	replay_row.add_child(_replay_button)
	_race_button = Button.new()
	_race_button.name = "RaceButton"
	_race_button.text = "Race This Run"
	_race_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_race_button.theme_type_variation = &"BBGhostButton"
	_race_button.pressed.connect(race_this_run)
	replay_row.add_child(_race_button)
	if GameManager.map_from_builder:
		main_menu_button.text = "Back to Builder"
	elif GameManager.is_story_run():
		main_menu_button.text = "Chapter Select"
		verdict_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_best_before_run = SaveManager.high_score

## Warm farm-style header and readable verdict, matching the VOLL title on the
## menu (the old slate "GAME OVER" banner clashed with the wooden panel).
func _style_header() -> void:
	header_label.visible = true
	header_label.add_theme_font_size_override("font_size", 44)
	header_label.add_theme_color_override("font_color", Color("7A3510"))
	header_label.add_theme_color_override("font_outline_color", Color("FFD98A"))
	header_label.add_theme_constant_override("outline_size", 10)
	header_label.add_theme_color_override("font_shadow_color", Color(0.35, 0.14, 0.03, 0.55))
	header_label.add_theme_constant_override("shadow_offset_x", 0)
	header_label.add_theme_constant_override("shadow_offset_y", 4)
	verdict_label.add_theme_color_override("font_color", Color("A8471A"))

func _small_label(node_name: String, color: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", color)
	l.visible = false
	return l

func _on_run_over(distance: int, best: int, is_new_best: bool, bounces: int) -> void:
	last_distance = distance
	last_best = best
	last_new_best = is_new_best
	last_bounces = bounces
	stars_label.text = "COINS  %d THIS RUN  ·  %d TOTAL" % [GameManager.stars, SaveManager.total_stars]
	var lines: Array[String] = []
	if not GameManager.admin_run and not GameManager.is_story_run():
		for award_id in SaveManager.run_awards:
			var award := SaveManager.get_award(award_id)
			var variety := SaveManager.variety_for_award(award_id)
			var reward := ("  →  %s unlocked" % SaveManager.get_variety_name(variety)) if not variety.is_empty() else ""
			lines.append("★ %s%s" % [String(award.get("name", award_id)).to_upper(), reward])
	_awards_label.text = "\n".join(PackedStringArray(lines))
	_awards_label.visible = not lines.is_empty()
	var progress_lines := PackedStringArray()
	if not GameManager.admin_run and not GameManager.is_custom_run():
		for line in [_best_delta_text(distance, best, is_new_best), _next_award_text()]:
			if not String(line).is_empty():
				progress_lines.append(line)
	_progress_label.text = "\n".join(progress_lines)
	_progress_label.visible = not progress_lines.is_empty()
	_online_label.text = _online_text(distance)
	_online_label.visible = not _online_label.text.is_empty()
	_apply_course_header()
	if GameManager.admin_run:
		_progress_label.text = "Practice run · rewards and records disabled"
		_progress_label.visible = true
		stars_label.visible = false
	best_value.get_parent().visible = not GameManager.admin_run and not GameManager.is_story_run()
	_replay_button.visible = not GameManager.tutorial and not GameManager.admin_run
	_race_button.visible = not GameManager.is_custom_run() and not GameManager.versus and not GameManager.admin_run
	show_results()

func _best_delta_text(distance: int, best: int, is_new_best: bool) -> String:
	if is_new_best:
		return "+%d m vs best" % (distance - _best_before_run) if _best_before_run > 0 else ""
	var short := best - distance
	return "Tied your best" if short <= 0 else "%d m short of your best" % short

func _apply_course_header() -> void:
	if not GameManager.is_custom_run():
		return
	header_label.visible = true
	if _header_art:
		_header_art.visible = false
	if GameManager.is_story_run():
		_apply_story_results()
		return
	if GameManager.cleared:
		header_label.text = "TUTORIAL COMPLETE!" if GameManager.tutorial else "COURSE CLEAR!"
		_progress_label.text = "You're ready for the real thing. Press PLAY on the menu!" if GameManager.tutorial else "You beat %s." % String(GameManager.custom_map.get("name", "this map"))
	else:
		header_label.text = "OUT OF BOUNCE!"
		_progress_label.text = "Map: %s" % String(GameManager.custom_map.get("name", "custom"))
	_progress_label.visible = true

func _apply_story_results() -> void:
	var chapter := GameManager.story_chapter
	var entry: Dictionary = StoryCampaign.CHAPTERS[chapter]
	var last_chapter := chapter == StoryCampaign.CHAPTERS.size() - 1
	var cleared := GameManager.cleared
	var practice := GameManager.admin_run
	if cleared:
		header_label.text = "STORY COMPLETE!" if last_chapter else "CHAPTER CLEAR!"
		if practice:
			header_label.text = "PRACTICE CLEAR!"
		else:
			var coins := GameManager.stars + GameManager.story_reward
			_progress_label.text = "%d coins banked" % coins
			if GameManager.story_reward > 0:
				_progress_label.text += " · %d first-clear bonus" % GameManager.story_reward
	else:
		header_label.text = "OUT OF BOUNCE!"
		_progress_label.text = "Reach the signal flag to bank your coins."
	_progress_label.visible = true
	stars_label.visible = not practice
	stars_label.text = "%s  ·  %d COINS FOUND" % [String(entry.name).to_upper(), GameManager.stars]
	bounce_back_button.text = "NEXT CHAPTER" if _can_continue_story() else ("PLAY AGAIN" if cleared else "RETRY CHAPTER")

func _can_continue_story() -> bool:
	return GameManager.is_story_run() and GameManager.story_reward > 0 and StoryCampaign.has_chapter(GameManager.story_chapter + 1)

func watch_replay() -> void:
	if not shown or _leaving:
		return
	var rec: Variant = get_tree().current_scene.get("recorder") if get_tree().current_scene else null
	if rec == null or String(rec.last_path).is_empty():
		AudioManager.play("deny")
		return
	var data := ReplayStore.load_replay(String(rec.last_path))
	if data.is_empty():
		AudioManager.play("deny")
		return
	_leaving = true
	AudioManager.play("click")
	GameManager.watch_replay(data)

## Replays the course of the run that just ended, with that run as a ghost.
func race_this_run() -> void:
	if not shown or _leaving:
		return
	var rec: Variant = get_tree().current_scene.get("recorder") if get_tree().current_scene else null
	var data := ReplayStore.load_replay(String(rec.last_path)) if rec != null and not String(rec.last_path).is_empty() else {}
	if not GameManager.can_race(data):
		AudioManager.play("deny")
		return
	_leaving = true
	AudioManager.play("go")
	GameManager.race_ghost(data)

func _online_text(distance: int) -> String:
	if GameManager.is_custom_run() or GameManager.admin_run:
		return ""
	if not Leaderboard.is_configured() or GameManager.versus:
		return ""
	if not Leaderboard.is_logged_in():
		return "Log in on the LEADERBOARD to post your best online"
	if distance > Leaderboard.online_best:
		return "Posting to the leaderboard..."
	if Leaderboard.online_rank > 0:
		return "WORLD RANK  #%d  ·  online best %d m" % [Leaderboard.online_rank, Leaderboard.online_best]
	return ""

func _on_score_posted(online_best: int, rank: int) -> void:
	if _online_label == null or not shown or GameManager.admin_run or GameManager.is_custom_run():
		return
	_online_label.text = "NEW ONLINE BEST  ·  WORLD RANK  #%d" % rank if rank > 0 else "Online best %d m" % online_best
	_online_label.visible = true

func _next_award_text() -> String:
	var pick := ""
	var pick_progress := -1.0
	for award: Dictionary in SaveManager.AWARDS:
		var award_id := String(award.id)
		if SaveManager.has_award(award_id):
			continue
		var p := SaveManager.award_progress(award_id)
		if p > pick_progress:
			pick = award_id
			pick_progress = p
	if pick.is_empty():
		return "ALL AWARDS EARNED"
	return "NEXT AWARD: %s — %s" % [String(SaveManager.get_award(pick).name).to_upper(), SaveManager.award_progress_text(pick)]

func show_results() -> void:
	_stop_loops()
	shown = true
	_leaving = false
	visible = true
	_since_shown = 0.0
	distance_label.text = "0 m"
	best_value.text = "%d m" % last_best
	bounces_value.text = "%d" % last_bounces
	verdict_label.text = _run_verdict()
	new_best_badge.visible = last_new_best
	new_best_badge.get_parent().visible = last_new_best
	bounce_back_button.release_focus()

	dim.color.a = 0.0
	panel.modulate.a = 0.0
	await get_tree().process_frame
	if not shown:
		return
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.9, 0.9)
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true).set_parallel()
	t.tween_property(dim, "color:a", 0.62, 0.22)
	t.tween_property(panel, "modulate:a", 1.0, 0.18)
	t.tween_property(panel, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_method(_set_distance_text, 0.0, float(last_distance), 0.5).set_delay(0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var button_pop := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	bounce_back_button.pivot_offset = bounce_back_button.size * 0.5
	bounce_back_button.scale = Vector2(0.96, 0.96)
	button_pop.tween_interval(0.3)
	button_pop.tween_property(bounce_back_button, "scale", Vector2(1.04, 1.04), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	button_pop.tween_property(bounce_back_button, "scale", Vector2.ONE, 0.16)
	if last_new_best:
		new_best_badge.pivot_offset = new_best_badge.size * 0.5
		_badge_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_loops()
		_badge_tween.tween_property(new_best_badge, "scale", Vector2(1.08, 1.08), 0.45).set_trans(Tween.TRANS_SINE)
		_badge_tween.tween_property(new_best_badge, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
	_hint_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_loops()
	_hint_tween.tween_property(hint_label, "modulate:a", 0.35, 0.7)
	_hint_tween.tween_property(hint_label, "modulate:a", 1.0, 0.7)
	await get_tree().create_timer(INPUT_GRACE, true, false, true).timeout
	if shown and is_inside_tree():
		bounce_back_button.grab_focus()

func _set_distance_text(v: float) -> void:
	distance_label.text = "%d m" % int(round(v))

func _run_verdict() -> String:
	if GameManager.is_story_run():
		var entry: Dictionary = StoryCampaign.CHAPTERS[GameManager.story_chapter]
		return String(entry.ending if GameManager.cleared and not GameManager.admin_run else entry.hint)
	if last_new_best:
		return "FRESH FIELDS! VOLL HAS NEVER ROLLED THIS FAR."
	if last_distance < 20:
		return "BUILD AHEAD OF VOLL, NOT UNDER IT."
	if last_bounces < 2:
		return "A TRAMPOLINE KEEPS VOLL SMILING."
	if last_distance >= maxi(1, int(last_best * 0.85)):
		return "SO CLOSE TO HOME. ONE MORE ROLL!"
	return "EVERY TUMBLE MAPS THE NEXT PATH."

func _stop_loops() -> void:
	if _badge_tween and _badge_tween.is_valid():
		_badge_tween.kill()
	if _hint_tween and _hint_tween.is_valid():
		_hint_tween.kill()
	new_best_badge.scale = Vector2.ONE
	hint_label.modulate.a = 1.0

func _process(delta: float) -> void:
	if shown:
		_since_shown += delta

func _accepting_input() -> bool:
	return shown and not _leaving and _since_shown >= INPUT_GRACE

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("restart") and _accepting_input():
		get_viewport().set_input_as_handled()
		restart()

func restart() -> void:
	if not shown or _leaving:
		return
	_leaving = true
	AudioManager.play("click")
	if _can_continue_story():
		GameManager.go_to_menu(true)
	else:
		GameManager.restart_run()

func go_to_menu() -> void:
	if not shown or _leaving:
		return
	_leaving = true
	AudioManager.play("click")
	GameManager.go_to_menu(GameManager.is_story_run())

func _on_state_changed(state: int) -> void:
	if state == GameManager.State.PLAYING:
		_best_before_run = SaveManager.high_score
	if state == GameManager.State.PLAYING and shown:
		shown = false
		_stop_loops()
		visible = false
