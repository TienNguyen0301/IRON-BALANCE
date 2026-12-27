shader_type canvas_item;
// Chan dung tron: nen mau `fill`, hinh nam giua, cat theo vong tron. `zoom` > 1 thi ghe sat mat.
uniform vec4 fill : source_color = vec4(0.16, 0.13, 0.14, 1.0);
uniform float zoom = 1.0;
uniform vec2 aim = vec2(0.5, 0.37);

void fragment() {
	vec2 at = (UV - 0.5) / zoom + mix(vec2(0.5), aim, step(1.001, zoom));
	vec4 c = texture(TEXTURE, clamp(at, 0.0, 1.0));
	if (at.x < 0.0 || at.y < 0.0 || at.x > 1.0 || at.y > 1.0) { c.a = 0.0; }
	float d = length(UV - 0.5);
	float soft = fwidth(d);
	vec3 back = fill.rgb * (1.35 - 0.9 * UV.y);
	COLOR = vec4(mix(back, c.rgb, c.a), 1.0 - smoothstep(0.5 - soft * 1.5, 0.5, d));
}
