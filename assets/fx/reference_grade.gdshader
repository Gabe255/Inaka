shader_type canvas_item;
// Pulls the screen toward the reference paintings' palette (tools/reference_grade.py).
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform sampler2D curves : filter_linear, repeat_disable;   // 256 x 4: day, sunset, night, indoor
uniform vec4 weights = vec4(1.0, 0.0, 0.0, 0.0);
uniform float amount = 1.0;

vec3 grade(vec3 c, float row) {
	float v = (row + 0.5) / 4.0;
	return vec3(texture(curves, vec2(c.r, v)).r, texture(curves, vec2(c.g, v)).g, texture(curves, vec2(c.b, v)).b);
}

void fragment() {
	vec3 c = texture(screen_texture, SCREEN_UV).rgb;
	vec3 g = grade(c, 0.0) * weights.x + grade(c, 1.0) * weights.y + grade(c, 2.0) * weights.z + grade(c, 3.0) * weights.w;
	COLOR = vec4(mix(c, g / max(weights.x + weights.y + weights.z + weights.w, 0.001), amount), 1.0);
}
