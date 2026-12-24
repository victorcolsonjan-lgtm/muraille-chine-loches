shader_type spatial;
render_mode unshaded, shadows_disabled;
// Lave : deux nappes qui défilent en sens contraire, croûte qui se fend, liseré incandescent autour des plaques.

global uniform float q_emission;

uniform sampler2D masks : repeat_enable, filter_linear_mipmap;
uniform float heat = 1.0;
uniform float fall = 0.0; // vitesse d'une coulée verticale
uniform float crust_amount : hint_range(0.0, 1.0) = 0.5;
uniform vec3 hot : source_color = vec3(1.0, 0.72, 0.30);
uniform vec3 warm : source_color = vec3(0.95, 0.22, 0.03);
uniform vec3 cold : source_color = vec3(0.13, 0.075, 0.065);
varying vec3 at;
varying float steep;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	steep = 1.0 - abs(normalize(mat3(MODEL_MATRIX) * NORMAL).y);
}

void fragment() {
	vec2 p = (at.xz + vec2(at.y * 0.5, at.y * 0.35 + TIME * fall)) * 0.075;
	vec2 bend = vec2(texture(masks, p * 0.6 + TIME * 0.006).r, texture(masks, p * 0.6 - TIME * 0.005 + 0.37).r) - 0.5;
	float a = texture(masks, p + bend * 0.22 + vec2(TIME * 0.010, TIME * 0.006)).r;
	float b = texture(masks, p * 2.6 - bend * 0.3 - vec2(TIME * 0.014, -TIME * 0.008)).r;
	float g = texture(masks, p * 5.0 + bend * 0.2).g;
	float k = a * 0.62 + b * 0.38;
	float edge = 1.0 - crust_amount * (1.0 - 0.7 * steep);
	float crust = smoothstep(edge - 0.03, edge + 0.05, k);
	float rim = smoothstep(edge - 0.16, edge, k) * (1.0 - crust);
	vec3 melt = mix(hot * 2.5, warm * 1.6, smoothstep(0.25, edge, k));
	melt += hot * rim * 1.3; // bord chauffé à blanc au contact des plaques
	vec3 plate = cold * (0.45 + 0.9 * g) + warm * 0.35 * smoothstep(0.60, 0.40, g) * (1.0 - smoothstep(edge, edge + 0.16, k));
	ALBEDO = mix(melt * heat * q_emission * (0.93 + 0.07 * sin(TIME * 1.4 + a * 9.0)), plate, crust);
}
