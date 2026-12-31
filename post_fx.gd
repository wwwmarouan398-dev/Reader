extends RefCounted

var layer: CanvasLayer
var rect: ColorRect
var mat: ShaderMaterial
var enabled = true
var motion_blur_enabled = true

func build(parent: Node):
	layer = CanvasLayer.new()
	layer.layer = 1
	parent.add_child(layer)

	var sh = Shader.new()
	sh.code = """shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 blur_vec = vec2(0.0, 0.0);
uniform float vignette_amt = 0.24;
uniform float grain_amt = 0.012;
uniform vec3 warm_tint = vec3(1.03, 1.00, 0.96);
void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_tex, uv).rgb;
	if (length(blur_vec) > 0.0005) {
		vec3 acc = col * 0.34;
		acc += texture(screen_tex, clamp(uv + blur_vec * 0.5, 0.0, 1.0)).rgb * 0.22;
		acc += texture(screen_tex, clamp(uv - blur_vec * 0.5, 0.0, 1.0)).rgb * 0.22;
		acc += texture(screen_tex, clamp(uv + blur_vec, 0.0, 1.0)).rgb * 0.11;
		acc += texture(screen_tex, clamp(uv - blur_vec, 0.0, 1.0)).rgb * 0.11;
		col = acc;
	}
	col *= warm_tint;
	vec2 centered = uv - vec2(0.5);
	float vig = 1.0 - dot(centered, centered) * vignette_amt * 2.2;
	col *= clamp(vig, 0.72, 1.0);
	float g = fract(sin(dot(uv * vec2(12.9898, 78.233) + TIME, vec2(43.21, 91.7))) * 43758.5453) - 0.5;
	col += g * grain_amt;
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
"""
	mat = ShaderMaterial.new()
	mat.shader = sh
	rect = ColorRect.new()
	rect.material = mat
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)

func set_mood(mood: int):
	if mood == 0:
		mat.set_shader_parameter("warm_tint", Vector3(1.02, 1.00, 0.96))
		mat.set_shader_parameter("vignette_amt", 0.22)
	elif mood == 1:
		mat.set_shader_parameter("warm_tint", Vector3(1.08, 0.98, 0.88))
		mat.set_shader_parameter("vignette_amt", 0.30)
	else:
		mat.set_shader_parameter("warm_tint", Vector3(0.98, 1.01, 1.03))
		mat.set_shader_parameter("vignette_amt", 0.20)

func set_active(on: bool):
	enabled = on
	rect.visible = on

func update_blur(vx: float, vy: float):
	if not enabled or not motion_blur_enabled:
		mat.set_shader_parameter("blur_vec", Vector2.ZERO)
		return
	var b = Vector2(clamp(vx, -0.012, 0.012), clamp(vy, -0.012, 0.012))
	mat.set_shader_parameter("blur_vec", b)
