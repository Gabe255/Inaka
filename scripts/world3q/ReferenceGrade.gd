extends CanvasLayer
## Screen-wide colour grade matched to the reference paintings, so the map and every
## character share one palette. Blends day → sunset → night with the clock; interiors use
## the café reference. Sits under the HUD and cinematic layers. Setting: "reference_grade".
const CURVES := preload("res://assets/fx/grade_curves.png")
const SHADER := preload("res://assets/fx/reference_grade.gdshader")
var rect: ColorRect
var mat: ShaderMaterial

func _ready() -> void:
	layer = 3
	rect = ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("curves", CURVES)
	rect.material = mat
	add_child(rect)

func refresh(hour: float, outdoor: bool) -> void:
	visible = bool(Settings.get_v("reference_grade", true))
	if not visible: return
	var w := Vector4(0, 0, 0, 1) if not outdoor else _sky(hour)
	mat.set_shader_parameter("weights", w)

static func _sky(h: float) -> Vector4:
	if h < 5.0 or h >= 20.5: return Vector4(0, 0, 1, 0)
	if h < 7.0:
		var a := (h - 5.0) / 2.0
		return Vector4(a, 0, 1.0 - a, 0)
	if h < 16.0: return Vector4(1, 0, 0, 0)
	if h < 18.0:
		var b := (h - 16.0) / 2.0
		return Vector4(1.0 - b, b, 0, 0)
	var c := (h - 18.0) / 2.5
	return Vector4(0, 1.0 - c, c, 0)
