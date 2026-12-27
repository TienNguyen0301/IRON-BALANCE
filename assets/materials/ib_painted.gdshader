shader_type spatial;
// Vat lieu cho model son theo concept. RGB = son (da co san bong khoi nhu tranh), A = phat sang.
// paint_keep: phan mau giu nguyen nhu tranh, phan con lai nhan den va bong do cua canh.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform float paint_keep : hint_range(0.0, 1.0) = 0.55;
uniform float glow : hint_range(0.0, 4.0) = 0.9;
uniform float hit : hint_range(0.0, 1.0) = 0.0;   // loe sang khi trung don
uniform vec4 tone : source_color = vec4(1.0);      // mau rieng cua vung, chi nhuom nhe

void fragment() {
	vec4 t = texture(paint, UV);
	t.rgb *= mix(vec3(1.0), tone.rgb, 0.6);
	ALBEDO = t.rgb * (1.0 - paint_keep);
	EMISSION = t.rgb * (paint_keep + glow * t.a) + hit * (t.rgb * 1.3 + vec3(0.22, 0.17, 0.11));
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
