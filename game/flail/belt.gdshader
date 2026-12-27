shader_type spatial;
render_mode depth_draw_opaque;
// Bang chuyen: tam cao su co go ngang va mui ten chi chieu, chay dung toc do that cua luat.
uniform vec2 size = vec2(2.0, 6.0);
uniform float speed = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float y = p.y - TIME * speed;
	float slat = smoothstep(0.0, 0.05, abs(fract(y / 0.5) - 0.5) - 0.42);
	vec3 c = mix(vec3(0.16, 0.14, 0.14), vec3(0.09, 0.08, 0.09), slat);
	float a = fract((y - abs(p.x) * -0.7) / 1.5);
	float arrow = step(0.42, a) * step(a, 0.58) * step(abs(p.x), min(0.62, size.x * 0.32));
	c = mix(c, vec3(0.92, 0.60, 0.16), arrow * 0.85);
	float rail = step(size.x * 0.5 - 0.13, abs(p.x));
	c = mix(c, vec3(0.62, 0.43, 0.17), rail);
	ALBEDO = c;
	EMISSION = vec3(0.9, 0.5, 0.1) * arrow * 0.25;
	ROUGHNESS = 0.8;
}
