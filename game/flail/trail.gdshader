shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Vet bua: giua trang nong, hai mep mem, co soi chay doc theo duong bua. UV.x: 0 duoi vet, 1 sat bua; UV.y: ngang vet.

void fragment() {
	float side = abs(UV.y * 2.0 - 1.0);
	float soft = 1.0 - side * side;
	float thread = 0.72 + 0.28 * sin(UV.y * 31.0 + sin(UV.x * 9.0) * 1.6);
	float core = smoothstep(0.42, 0.0, side) * COLOR.a * smoothstep(0.25, 1.0, UV.x);
	float a = COLOR.a * soft * mix(thread, 1.0, core);
	ALBEDO = mix(COLOR.rgb, vec3(1.0, 0.97, 0.88), core * 0.75) * a * 1.15;
	ALPHA = a * 0.35;
}
