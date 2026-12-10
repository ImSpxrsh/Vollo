class_name VollSkin
extends RefCounted

const PAINT_KIT := {"id": "paint_kit", "name": "Paint Kit", "cost": 20}
const TRAILS := [
	{"id": "classic", "name": "Classic", "cost": 0},
	{"id": "off", "name": "No trail", "cost": 0},
	{"id": "trail_ember", "name": "Ember", "cost": 25},
	{"id": "trail_aurora", "name": "Aurora", "cost": 35},
]

static func normalize(value: Variant) -> Dictionary:
	var skin: Dictionary = value if value is Dictionary else {}
	var paint := str(skin.get("paint", "")).to_lower()
	if paint.length() != 6 or not Color.html_is_valid(paint):
		paint = ""
	var trail := str(skin.get("trail", "classic"))
	if trail_info(trail).is_empty():
		trail = "classic"
	return {"paint": paint, "trail": trail}

static func trail_info(id: String) -> Dictionary:
	for option: Dictionary in TRAILS:
		if option.id == id:
			return option
	return {}

static func purchase_info(id: String) -> Dictionary:
	if id == PAINT_KIT.id:
		return PAINT_KIT
	var trail := trail_info(id)
	return trail if int(trail.get("cost", 0)) > 0 else {}

static func texture_path(variety: String, skin: Dictionary, dead := false) -> String:
	var base := "white" if not str(skin.get("paint", "")).is_empty() else variety
	var suffix := "_dead" if dead else ""
	var path := "res://assets/art/variety_%s%s.png" % [base, suffix]
	if base.is_valid_identifier() and ResourceLoader.exists(path):
		return path
	return "res://assets/art/variety_yellow%s.png" % suffix

static func tint(skin: Dictionary) -> Color:
	return Color.from_string(str(skin.get("paint", "")), Color.WHITE)

static func body_color(base_color: Color, skin: Dictionary) -> Color:
	if str(skin.get("paint", "")).is_empty():
		return base_color
	return tint(skin)

static func style_trail(line: Line2D, skin: Dictionary, color: Color) -> void:
	var id := str(skin.get("trail", "classic"))
	line.visible = id != "off"
	line.width = 23.0
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	var gradient := Gradient.new()
	match id:
		"trail_ember":
			gradient.set_color(0, Color("D22D3900"))
			gradient.set_color(1, Color("FFE093CB"))
			gradient.add_point(0.65, Color("F87551B8"))
		"trail_aurora":
			gradient.set_color(0, Color("F793FF00"))
			gradient.set_color(1, Color("61EFCCD0"))
			gradient.add_point(0.63, Color("9A8EFFA6"))
		_:
			gradient.set_color(0, Color(color, 0.0))
			gradient.set_color(1, Color(color, 0.42))
	line.gradient = gradient

static func from_replay(replay: Dictionary, index: int) -> Dictionary:
	var skins: Variant = replay.get("skins", [])
	if skins is Array and index < skins.size():
		return normalize(skins[index])
	return {}
