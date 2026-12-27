shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Duoi vuc: may mu troi cham, hoac dung nham co lop vo den nut ra. Dung anh nhieu lap lien, nhe cho dien thoai.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec4 low : source_color;
uniform vec4 high : source_color;
uniform float lava = 0.0;
varying vec2 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }

void fragment() {
	float t = TIME * 0.006;
	float n = texture(noise, at * 0.022 + vec2(t, t * 0.6)).r * 0.6 + texture(noise, at * 0.055 - vec2(t * 1.4, -t)).r * 0.4;
	if (lava > 0.5) {
		float crust = smoothstep(0.47, 0.60, n);
		float vein = 1.0 - smoothstep(0.0, 0.035, abs(n - 0.53));
		ALBEDO = mix(high.rgb, low.rgb, crust * 0.9) * (0.75 + 0.35 * smoothstep(0.62, 0.38, n)) + vec3(1.0, 0.62, 0.18) * vein * 0.30;
	} else {
		ALBEDO = mix(low.rgb, high.rgb, smoothstep(0.36, 0.66, n));
	}
}
