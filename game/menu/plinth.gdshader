shader_type spatial;
render_mode cull_back;
// Be da o sanh: da sam duc khoi, vien dong, vong ky hieu phat sang tho theo mau vung, bong mem duoi chan va duoi bua.
uniform vec3 tone : source_color = vec3(0.4, 0.85, 0.9);
uniform vec2 load_at = vec2(-0.7, 0.4);     // cho dat bua
uniform float load_r = 0.0;                 // 0: khong cam bua
varying vec3 at;
varying float up;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float line(float v, float w) { float a = fwidth(v); return 1.0 - smoothstep(w, w + a * 1.5, abs(v)); }
float bar(vec2 p, vec2 a, vec2 b) {
	vec2 q = b - a; float h = clamp(dot(p - a, q) / dot(q, q), 0.0, 1.0);
	return 1.0 - smoothstep(0.09, 0.09 + 0.16, length(p - a - q * h));
}

void vertex() { at = VERTEX; up = NORMAL.y; }

void fragment() {
	vec2 p = at.xz;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU + 0.5;
	float grain = noise(p * 9.0) * 0.6 + noise(p * 27.0) * 0.4;
	vec3 stone = vec3(0.062, 0.055, 0.066) * (0.72 + 0.62 * grain);
	vec3 bronze = vec3(0.62, 0.40, 0.16) * (0.75 + 0.4 * grain);
	float metal = 0.0;
	vec3 lit = vec3(0.0);
	if (up > 0.7) {
		// khoi da: vong trong 8 vien, vong ngoai 16 vien, moi vien dam nhat khac nhau
		float ring = r < 0.50 ? 0.0 : r < 0.80 ? 1.0 : 2.0;
		float n = ring == 1.0 ? 8.0 : 16.0;
		float cell = a * n + 0.5 * ring;
		if (ring > 0.0) {
			stone *= 0.82 + 0.36 * hash(vec2(floor(mod(cell, n)), ring));
			float seam = (0.5 - abs(fract(cell) - 0.5)) / n * TAU * r;
			stone *= 0.35 + 0.65 * smoothstep(0.004, 0.016, seam);
		}
		for (int i = 0; i < 3; i++) {
			float g = i == 0 ? 0.50 : i == 1 ? 0.80 : 0.955;
			stone *= 1.0 - 0.72 * line(r - g, 0.006);
			stone += 0.025 * line(r - g - 0.014, 0.003);
		}
		// hoa van khac o giua: sao tam canh
		float t = abs(fract(a * 8.0) - 0.5) * 2.0;
		float star = r - mix(0.44, 0.20, t);
		stone *= 1.0 - 0.45 * line(star, 0.006);
		lit += tone * 0.22 * line(star, 0.005);
		// vong ky hieu
		float k = a * 36.0;
		vec2 q = vec2((fract(k) - 0.5) * TAU * r / 36.0, r - 0.877) / 0.052;
		float id = floor(k);
		float h1 = hash(vec2(id, 1.0)); float h2 = hash(vec2(id, 2.0)); float h3 = hash(vec2(id, 3.0));
		float left = -0.5 + h1 * 0.4;
		float mark = bar(q, vec2(left, -0.8), vec2(left, 0.8));
		mark = max(mark, bar(q, vec2(left, h2 - 0.5), vec2(0.5, h2 > 0.5 ? 0.8 : -0.8)));
		mark = max(mark, h3 > 0.5 ? bar(q, vec2(0.5, -0.8), vec2(0.5, 0.2)) : 0.0);
		float breath = 0.80 + 0.20 * sin(TIME * 1.7) + 0.16 * sin(TIME * 1.1 - a * TAU * 2.0);
		float band = (r - 0.877) / 0.07;
		lit += tone * mark * 1.7 * breath;
		lit += tone * 0.12 * breath * exp(-band * band);
		// vien dong
		float rim = smoothstep(1.045, 1.052, r);
		stone = mix(stone, bronze, rim);
		metal = rim * 0.55;
		// bong mem
		vec2 foot = p / vec2(0.36, 0.27);
		float dark = 0.62 * exp(-dot(foot, foot));
		if (load_r > 0.0) {
			vec2 l = (p - load_at) / load_r;
			dark = max(dark, 0.72 * exp(-dot(l, l) * 1.1));
		}
		stone *= 1.0 - dark;
		lit *= 1.0 - dark;
	} else {
		float cell = a * 28.0;
		float seam = 0.5 - abs(fract(cell) - 0.5);
		stone *= 0.62 * (0.85 + 0.3 * hash(vec2(floor(cell), 7.0))) * (0.4 + 0.6 * smoothstep(0.02, 0.07, seam));
	}
	ALBEDO = stone;
	METALLIC = metal;
	ROUGHNESS = 0.87 - 0.25 * metal;
	SPECULAR = 0.35;
	EMISSION = lit;
}
