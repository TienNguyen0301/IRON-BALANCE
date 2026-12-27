shader_type spatial;
// Mon do xep tu cac khoi mau tron da gop lam mot luoi (batch.gd). Mau nam o dinh; UV.x: tu phat sang, UV.y: do nham.

void fragment() {
	vec3 c = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	ALBEDO = c;
	EMISSION = c * UV.x;
	ROUGHNESS = UV.y;
}
