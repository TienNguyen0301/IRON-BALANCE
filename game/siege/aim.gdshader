shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// Vung nga khi ngam: vien dam co toi ben ngoai, khac net xoay, long sang nhe. size de vien deu khi vung bi keo dai.
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 size = vec2(2.0);

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * size * 0.5;
	vec2 half_size = size * 0.5 - 0.06;
	float round_by = min(half_size.x, half_size.y);
	vec2 q = abs(p) - half_size + round_by;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
	float a = atan(p.y, p.x) / TAU * 12.0 + TIME * 0.8;
	float line = smoothstep(0.02, 0.0, abs(d + 0.10) - 0.07);
	float dark = smoothstep(0.03, 0.0, abs(d + 0.10) - 0.12);
	float dash = mix(0.45, 1.0, step(0.35, fract(a)));
	float inside = step(d, -0.1);
	ALBEDO = mix(vec3(0.08, 0.05, 0.04), tint.rgb, max(line, inside * (1.0 - dark)));
	ALPHA = clamp(line * dash + dark * 0.75 + inside * (0.20 + 0.06 * sin(TIME * 8.0)), 0.0, 1.0);
}
