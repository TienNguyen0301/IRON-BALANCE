shader_type canvas_item;
// Nen sanh: canh cua vung dang choi. Mot lan doc hinh: toi dan o mep, sang quanh nguoi, troi rat cham.
uniform vec3 tone = vec3(0.6, 0.8, 1.0);
uniform float dim = 1.0;            // vung sang trang (bang) thi ha bot
uniform float shift = 0.0;          // thi sai theo goc xoay nguoi
uniform vec2 focus = vec2(0.5, 0.5);
uniform float tall = 1.8;

void fragment() {
	vec2 uv = (UV - 0.5) * 0.955 + 0.5 + vec2(shift + sin(TIME * 0.11) * 0.007, sin(TIME * 0.083) * 0.005);
	vec3 c = texture(TEXTURE, uv).rgb;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.84);
	float y = SCREEN_UV.y;
	float open = smoothstep(-0.02, 0.24, y) * (1.0 - smoothstep(0.66, 0.92, y));
	vec2 d = (SCREEN_UV - focus) * vec2(1.35, tall);
	float near = exp(-dot(d, d) * 3.6);
	c *= dim * mix(0.17, 0.52, open) * (0.86 + 0.42 * near);
	c *= 1.0 - 0.34 * smoothstep(0.24, 0.46, abs(SCREEN_UV.x - 0.5));      // hai ben lui xuong cho chu de doc
	c += tone * near * (0.085 + 0.012 * sin(TIME * 0.9));
	COLOR = vec4(c, COLOR.a);
}
