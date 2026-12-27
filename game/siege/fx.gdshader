shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Mot tam hinh hieu ung. glow = 0: phu len canh, glow = 1: cong sang; cut: tan dan tu ngoai vao.
uniform sampler2D tex : source_color, filter_linear, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 1.0;
uniform float glow = 0.3;
uniform float cut = 0.0;
uniform float mono = 0.0;                // 1: bo mau goc cua hinh, chi lay do sang roi nhuom theo tint (lua cam nhuom xanh khong bi thanh mau bun)

uniform vec4 keep = vec4(-9.0);           // cho hai nguoi dang dung tren man hinh (0..1)
uniform float soft = 0.0;                // ban kinh khoang thua quanh nguoi, 0 = khong thua

void fragment() {
	vec4 t = texture(tex, UV);
	float a = t.a * smoothstep(cut - 0.02, cut + 0.3, t.a + 0.02) * tint.a;
	if (soft > 0.0) {                    // khoi va lua mong han di o cho nguoi dung, luc nao cung thay nguoi
		vec2 fit = vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
		float d = min(length((SCREEN_UV - keep.xy) * fit), length((SCREEN_UV - keep.zw) * fit));
		a *= mix(0.16, 1.0, smoothstep(soft * 0.5, soft, d));
	}
	float v = max(t.r, max(t.g, t.b));
	vec3 dyed = mix(tint.rgb * v, vec3(v), smoothstep(0.62, 1.0, min(t.r, min(t.g, t.b))) * 0.85);
	ALBEDO = mix(t.rgb * tint.rgb, dyed, mono) * power * a;
	ALPHA = a * (1.0 - glow);
}
