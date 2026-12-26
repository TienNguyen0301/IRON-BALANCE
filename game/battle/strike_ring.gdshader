shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Vong danh tren mat duong: vien net dut khi chua san sang, vien lien + nhip dap khi READY.
uniform vec4 tint : source_color = vec4(1.0);
uniform float ready = 0.0;
uniform float square = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = mix(length(p), max(abs(p.x), abs(p.y)), square);
	float a = atan(p.y, p.x) / TAU * 20.0 + TIME * 0.4;
	float dash = mix(step(0.45, fract(a)), 1.0, ready);
	float edge = smoothstep(0.90, 0.92, r) * (1.0 - smoothstep(0.985, 1.0, r));
	float fill = (1.0 - step(0.9, r)) * (0.10 + ready * (0.10 + 0.07 * sin(TIME * 7.0)));
	ALBEDO = tint.rgb;
	ALPHA = (edge * dash * 0.9 + fill) * tint.a;
}
