shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Vong tien do nam tren san: phan da dat to sang, phan con lai mo.
uniform float fill = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 0.78, 0.35, 1.0);
uniform float thick = 0.20;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float turn = fract(atan(p.x, -p.y) / 6.2831853);
	float edge = fwidth(r) * 1.5;
	float band = smoothstep(1.0, 1.0 - edge, r) * smoothstep(1.0 - thick - edge, 1.0 - thick, r);
	float on = step(turn, fill) * step(0.001, fill);
	float head = on * smoothstep(0.05, 0.0, fill - turn);
	ALBEDO = mix(vec3(0.05, 0.05, 0.07), tint.rgb * (1.0 + 0.5 * head), on);
	ALPHA = band * mix(0.55, 1.0, on) + (1.0 - step(1.0 - thick, r)) * 0.10 * step(0.001, fill);
}
