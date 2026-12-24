shader_type spatial;
render_mode cull_back, depth_draw_always, blend_mix, specular_schlick_ggx;
// Spectres et entités, en une seule passe : liseré de Fresnel, brume qui défile, bas du corps effiloché, dissolution.

global uniform float q_emission;

uniform vec3 aura : source_color = vec3(0.4, 0.9, 1.0);
uniform sampler2D masks : repeat_enable, filter_linear_mipmap;
uniform float body : hint_range(0.0, 1.0) = 0.84; // 0 : liseré seul, posé par-dessus une entité vivante
uniform float glow = 0.0;
uniform float pivot = 0.0;
// états, pilotés par le jeu
uniform float vanish : hint_range(0.0, 1.0) = 0.0;
uniform float hurt : hint_range(0.0, 1.0) = 0.0;
uniform float twitch : hint_range(0.0, 1.0) = 0.0; // SURREAL_TWITCH, bris de garde, exécution

varying vec3 at;
varying float low;

void vertex() {
	float y = VERTEX.y + pivot;
	low = smoothstep(1.0, 0.1, y) * step(0.01, body);
	VERTEX.x += (sin(TIME * 2.3 + y * 6.0) * 0.045 + sin(TIME * 3.7 + y * 11.0) * 0.018) * low;
	VERTEX.z += (cos(TIME * 1.9 + y * 5.0) * 0.04 - 0.05) * low;
	// tressaillement : des tranches du corps se décalent
	VERTEX.x += (fract(sin(floor(y * 9.0) * 78.2 + floor(TIME * 22.0) * 12.9) * 43758.5) - 0.5) * 0.12 * twitch * step(0.01, body);
	VERTEX += NORMAL * (vanish * 0.05 + (body < 0.01 ? 0.004 : 0.0));
	at = VERTEX + vec3(0.0, pivot, 0.0);
}

void fragment() {
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 2.2);
	vec2 u = vec2(at.x + at.z * 0.7, at.y);
	float mist = texture(masks, u * 0.55 + vec2(TIME * 0.03, TIME * 0.09)).r * 0.6 + texture(masks, u * 1.3 - vec2(TIME * 0.05, -TIME * 0.14)).r * 0.4;
	float n = texture(masks, u * 1.7).g * 0.6 + mist * 0.4;
	if (n < vanish * 1.05) { discard; }
	vec3 base = COLOR.rgb * COLOR.rgb;
	float beat = 1.0 + twitch * (1.4 + sin(TIME * 47.0));
	ALBEDO = base * 0.55 * step(0.01, body);
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	EMISSION = (base * 0.10 * step(0.01, body) + mix(COLOR.rgb, aura, 0.5) * glow * 1.5
		+ aura * f * (0.24 + 0.42 * mist) * beat
		+ aura * smoothstep(0.12, 0.0, n - vanish) * step(0.01, vanish) * 3.0
		+ vec3(1.0, 0.9, 0.8) * hurt) * q_emission;
	float solid = mix(body, 0.22 + 0.2 * mist, low * 0.85) + f * 0.25 + glow;
	ALPHA = clamp(body < 0.01 ? (f * (0.4 + mist) + 0.15) * twitch : solid, 0.0, 1.0);
}
