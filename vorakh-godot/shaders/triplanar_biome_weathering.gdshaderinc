// Pierre, roche, bois, métal, neige : projection dans le monde, donc jamais d'étirement ni de couture entre pièces.
// LITE (profils ULTRA_LOW et LOW) : un seul axe et pas de relief, 3 lectures de texture au lieu de 11.

global uniform float q_normal;
global uniform float q_emission;

uniform sampler2D surface : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // RVB dessin, A hauteur
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D masks : repeat_enable, filter_linear_mipmap; // R taches, V grain, B fissures
uniform vec3 tint : source_color = vec3(1.0);
uniform float metres = 2.0;
uniform float gain = 1.3;
uniform float normal_power = 1.2;
uniform float rough_low = 0.78; // sur les bosses
uniform float rough_high = 0.92; // dans les creux
uniform float metal = 0.0;
// patine du biome
uniform vec3 top_color : source_color = vec3(0.7, 0.76, 0.84);
uniform float top_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 low_color : source_color = vec3(0.05);
uniform float low_amount : hint_range(0.0, 1.0) = 0.0;
uniform float damp : hint_range(0.0, 1.0) = 0.0;
uniform float cracks : hint_range(0.0, 1.0) = 0.0;
uniform vec3 crack_glow : source_color = vec3(0.0);
uniform bool anchored = false; // pièce mobile : la matière voyage avec elle

// pose : 0 projetée dans le monde ; 1 rangs horizontaux qui montent la pente (toits, enduit) ; 2 fil le long de la pièce (bois)
uniform int laying = 0;

varying vec3 rel; // depuis le centre de la pièce, tournée comme elle
varying vec3 along; // sa plus grande longueur
varying vec3 broad; // la suivante
varying float shift;
varying vec3 at;
varying vec3 way;

void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	at = anchored ? m * VERTEX : (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rel = m * VERTEX;
	vec3 size = vec3(length(m[0]), length(m[1]), length(m[2]));
	int big = size.x >= size.y && size.x >= size.z ? 0 : (size.y >= size.z ? 1 : 2);
	int mid = big == 0 ? (size.y >= size.z ? 1 : 2) : (big == 1 ? (size.x >= size.z ? 0 : 2) : (size.x >= size.y ? 0 : 1));
	along = m[big] / size[big];
	broad = m[mid] / size[mid];
	shift = anchored ? 0.37 : fract(sin(dot(MODEL_MATRIX[3].xyz, vec3(12.99, 78.23, 37.72))) * 437.5);
	// normale juste même sur une pièce étirée
	way = normalize(m * (NORMAL / vec3(dot(m[0], m[0]), dot(m[1], m[1]), dot(m[2], m[2]))));
}

void fragment() {
	vec3 n = normalize(way);
	vec4 s;
	if (laying > 0) { // une seule projection, dans le repère de la pièce
		vec3 up = vec3(0.0, 1.0, 0.0);
		vec2 off = vec2(shift, 0.0);
		if (laying == 2) {
			bool butt = abs(dot(n, normalize(along))) > 0.8; // en bout
			up = butt ? normalize(broad) : normalize(along);
			off = vec2(shift, fract(shift * 7.3));
		} else if (abs(n.y) > 0.995) {
			up = vec3(0.0, 0.0, 1.0);
		}
		vec3 side = normalize(cross(up, n));
		vec3 rise = cross(n, side);
		vec2 uv = vec2(dot(rel, side), -dot(rel, rise)) / metres + off;
		s = texture(surface, uv);
#ifndef LITE
		vec2 t = texture(relief, uv).xy * 2.0 - 1.0;
		n = normalize(n + (side * t.x + rise * t.y) * normal_power * q_normal);
#endif
	} else {
		vec3 p = at / metres;
		vec2 ux = vec2(-p.z * sign(n.x), -p.y);
		vec2 uy = vec2(p.x, p.z);
		vec2 uz = vec2(p.x * sign(n.z), -p.y);
#ifdef LITE
		vec3 a = abs(n);
		s = a.y > max(a.x, a.z) ? texture(surface, uy) : (a.x > a.z ? texture(surface, ux) : texture(surface, uz));
#else
		vec3 w = pow(abs(n), vec3(7.0));
		w /= w.x + w.y + w.z;
		s = texture(surface, ux) * w.x + texture(surface, uy) * w.y + texture(surface, uz) * w.z;
		vec3 tx = texture(relief, ux).xyz * 2.0 - 1.0;
		vec3 ty = texture(relief, uy).xyz * 2.0 - 1.0;
		vec3 tz = texture(relief, uz).xyz * 2.0 - 1.0;
		float power = normal_power * q_normal;
		n = normalize(n
			+ (vec3(0.0, 0.0, -sign(n.x)) * tx.x + vec3(0.0, 1.0, 0.0) * tx.y) * w.x * power
			+ (vec3(1.0, 0.0, 0.0) * ty.x - vec3(0.0, 0.0, 1.0) * ty.y) * w.y * power
			+ (vec3(sign(n.z), 0.0, 0.0) * tz.x + vec3(0.0, 1.0, 0.0) * tz.y) * w.z * power);
#endif
	}
	float h = s.a;
	// deux échelles de variation : casse la répétition à 5 m et à 23 m
	vec2 wide = at.xz * 0.043 + at.y * vec2(0.031, 0.043);
	vec3 m1 = texture(masks, wide).rgb;
	vec3 m2 = texture(masks, at.zx * 0.19 + at.y * vec2(0.17, -0.19)).rgb;
	vec3 c = s.rgb * gain * tint * pow(COLOR.rgb, vec3(2.2));
	c *= 0.74 + 0.34 * m1.r + 0.18 * m2.r;
	float r = mix(rough_high, rough_low, h);
	float ao = mix(0.42, 1.0, smoothstep(0.0, 0.55, h));
	// coulures et salissures : dans les creux, et en traînées sur les faces verticales
	float upright = 1.0 - smoothstep(0.3, 0.8, abs(way.y));
	float streak = texture(masks, vec2(at.x + at.z, at.y * 0.09) * 0.24).r;
	float dirt = low_amount * clamp(smoothstep(0.62, 0.15, h) * 0.55 + upright * smoothstep(0.52, 0.8, streak) * 0.8 + smoothstep(0.55, 0.85, m1.r) * 0.35, 0.0, 1.0);
	c = mix(c, low_color * (0.6 + 0.8 * m2.g), dirt * 0.8);
	r = mix(r, 0.34, damp * dirt);
	// fissures
	float crack = m2.b * cracks * smoothstep(0.35, 0.6, m1.r);
	c *= 1.0 - 0.8 * crack;
	ao *= 1.0 - 0.6 * crack;
	EMISSION = crack_glow * crack * q_emission * (0.75 + 0.25 * sin(TIME * 1.1 + m1.r * 20.0));
	// neige, cendre, poussière ou mousse : sur ce qui regarde le ciel, par plaques, d'abord dans les creux
	float cover = top_amount * smoothstep(0.40, 0.74, n.y + (m2.r - 0.5) * 0.55 + (0.5 - h) * 0.22) * smoothstep(1.0 - top_amount, 1.15 - top_amount * 0.6, m1.r * 0.6 + m2.g * 0.25 + 0.3);
	c = mix(c, top_color * (0.82 + 0.3 * m2.g), cover);
	r = mix(r, 0.9, cover);
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = metal * (1.0 - cover) * (1.0 - dirt * 0.7);
	SPECULAR = 0.4;
	AO = mix(ao, 1.0, cover);
	AO_LIGHT_AFFECT = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(mix(n, normalize(way), cover * 0.7)), 0.0)).xyz);
}
