shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// Khien cua trum: vo cau sang o vien, loe len khi bi nem trung.
uniform vec4 tint : source_color = vec4(1.0, 0.62, 0.22, 1.0);
uniform float hit = 0.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec2 g = UV * vec2(14.0, 9.0);
	g.x += step(1.0, mod(g.y, 2.0)) * 0.5;
	vec2 c = abs(fract(g) - 0.5);
	float line = smoothstep(0.43, 0.49, max(c.x, c.y));
	ALBEDO = tint.rgb * (1.0 + hit * 1.5);
	ALPHA = clamp(rim * 0.75 + line * (0.12 + 0.35 * hit) + 0.05 + hit * 0.25, 0.0, 1.0);
}
