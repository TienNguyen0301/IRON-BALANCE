shader_type canvas_item;
// Vien man hinh loe mau, dam o mep va tan dan vao trong.
uniform vec4 tone : source_color = vec4(0.74, 0.0, 0.04, 0.0);
uniform vec2 size = vec2(1080.0, 1920.0);
uniform float deep = 160.0;

void fragment() {
	vec2 p = UV * size;
	float edge = min(min(p.x, p.y), min(size.x - p.x, size.y - p.y));
	COLOR = vec4(tone.rgb, tone.a * clamp(1.0 - edge / deep, 0.0, 1.0));
}
