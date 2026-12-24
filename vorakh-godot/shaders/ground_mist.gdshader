shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Brume basse : deux bruits qui se croisent, effacée aux bords et près de la caméra. Une lecture de profondeur en moins : tient sur mobile.

uniform sampler2D masks : repeat_enable, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.2, 0.27, 0.36);
uniform float strength = 0.4;
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = vec2(at.x + at.z * 0.37, at.y * 1.6);
	float a = texture(masks, p * 0.055 + vec2(TIME * 0.006, 0.0)).r;
	float b = texture(masks, p * 0.13 - vec2(TIME * 0.009, TIME * 0.002)).r;
	vec2 e = smoothstep(vec2(0.0), vec2(0.18, 0.0), UV) * smoothstep(vec2(1.0), vec2(0.82, 1.0), UV);
	float height = pow(UV.y, 1.5) * smoothstep(1.0, 0.86, UV.y);
	ALBEDO = color * (0.8 + 0.5 * b);
	ALPHA = strength * smoothstep(0.28, 0.85, a * 0.6 + b * 0.5) * e.x * height * smoothstep(1.5, 4.0, length(VERTEX));
}
