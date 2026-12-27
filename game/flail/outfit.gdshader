shader_type spatial;
// Nhu ib_painted, nhung doi mau ba mang vai: khan xanh ngoc, ao kem, do sam. Giu nguyen net son va da nguoi.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform float paint_keep : hint_range(0.0, 1.0) = 0.55;
uniform float glow : hint_range(0.0, 4.0) = 0.9;
uniform vec3 scarf : source_color = vec3(0.25, 0.55, 0.53);
uniform vec3 shirt : source_color = vec3(0.85, 0.76, 0.62);
uniform vec3 dark : source_color = vec3(0.30, 0.29, 0.31);

vec3 swap(vec3 c, vec3 to, float base) {
	return to * clamp(dot(c, vec3(0.30, 0.59, 0.11)) / base, 0.0, 1.9);
}

void fragment() {
	vec4 t = texture(paint, UV);
	vec3 s = pow(t.rgb, vec3(1.0 / 2.2));                      // tinh vung mau theo mau nhin thay
	float hi = max(s.r, max(s.g, s.b));
	float lo = min(s.r, min(s.g, s.b));
	float sat = (hi - lo) / max(hi, 0.001);
	float teal = smoothstep(0.03, 0.10, min(s.g, s.b) - s.r);
	float cream = smoothstep(0.62, 0.74, hi) * (1.0 - smoothstep(0.30, 0.40, sat)) * (1.0 - teal);
	float grey = (1.0 - smoothstep(0.50, 0.62, hi)) * (1.0 - smoothstep(0.16, 0.26, sat)) * (1.0 - teal);
	vec3 c = mix(t.rgb, swap(t.rgb, scarf, 0.19), teal);
	c = mix(c, swap(t.rgb, shirt, 0.58), cream);
	c = mix(c, swap(t.rgb, dark, 0.055), grey);
	ALBEDO = c * (1.0 - paint_keep);
	EMISSION = c * (paint_keep + glow * t.a);
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
