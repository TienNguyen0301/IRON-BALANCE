shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
// Vien sang quanh nguoi choi va doi thu: ve lai than nguoi, phong ra theo phap tuyen, chi hien mat sau.
uniform vec3 tint : source_color = vec3(1.0);
uniform float wide = 0.03;

void vertex() {
	vec3 eye = (MODELVIEW_MATRIX * vec4(VERTEX + NORMAL * wide, 1.0)).xyz;
	eye *= 1.0 + 0.28 / length(eye);     // lui ra sau than doc theo tia nhin: chi con vien ngoai, khong lot vao giua nguoi
	POSITION = PROJECTION_MATRIX * vec4(eye, 1.0);
}

void fragment() {
	ALBEDO = tint;
}
