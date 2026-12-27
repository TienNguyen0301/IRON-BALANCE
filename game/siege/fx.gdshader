shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Mot tam hinh hieu ung. glow = 0: phu len canh, glow = 1: cong sang; cut: tan dan tu ngoai vao.
uniform sampler2D tex : source_color, filter_linear, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 1.0;
uniform float glow = 0.3;
uniform float cut = 0.0;

void fragment() {
	vec4 t = texture(tex, UV);
	float a = t.a * smoothstep(cut - 0.02, cut + 0.3, t.a + 0.02) * tint.a;
	ALBEDO = t.rgb * tint.rgb * power * a;
	ALPHA = a * (1.0 - glow);
}
