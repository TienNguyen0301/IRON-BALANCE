shader_type canvas_item;
// Nut tron va vong tron huong dan, ve bang phep tinh tren mot o vuong: khong dung lai hinh tung khung nen nhe,
// va khong bi vet lac khi may ve som hon luc hinh chep xong.
uniform float side = 300.0;          // canh o vuong, theo diem man hinh goc
uniform float r = 104.0;             // ban kinh vong chinh
uniform float thick = 14.0;
uniform vec4 back : source_color = vec4(0.0);      // dia nen
uniform float back_r = 0.0;
uniform vec4 core : source_color = vec4(0.0);      // long nut
uniform float core_r = 0.0;
uniform vec4 track : source_color = vec4(0.0);
uniform vec4 arc : source_color = vec4(0.0);
uniform float turn = 0.0;            // cho bat dau cua cung sang, tinh theo vong, 0 la tren dinh
uniform float len = 0.0;             // dai bao nhieu vong
uniform vec4 more : source_color = vec4(0.0);      // cung thu hai, nam ngoai
uniform float more_len = 0.0;
uniform vec4 knob : source_color = vec4(0.0);      // nut tron o dau cung sang
uniform vec4 knob_rim : source_color = vec4(0.0);

void put(inout vec4 c, vec4 t, float a) {
	a = clamp(a, 0.0, 1.0) * t.a;
	float all = a + c.a * (1.0 - a);
	c = vec4((t.rgb * a + c.rgb * c.a * (1.0 - a)) / max(all, 0.0001), all);
}

float sweep(vec2 p, float from, float part) {
	float at = fract(atan(p.x, -p.y) / TAU - from + 1.0);
	return part >= 0.999 ? 1.0 : step(at, part);
}

void fragment() {
	vec2 p = (UV - 0.5) * side;
	float d = length(p);
	float e = max(fwidth(p.x), 0.5);       // be rong mot diem anh, de mep min
	vec4 c = vec4(0.0);
	put(c, back, (back_r - d) / e + 0.5);
	put(c, core, (core_r - d) / e + 0.5);
	float band = (thick * 0.5 - abs(d - r)) / e + 0.5;
	put(c, track, band);
	put(c, arc, clamp(band, 0.0, 1.0) * sweep(p, turn, len));
	put(c, more, clamp((4.5 - abs(d - r - 18.0)) / e + 0.5, 0.0, 1.0) * sweep(p, 0.0, more_len));
	if (knob.a > 0.0) {
		float a = (turn + len) * TAU;
		float k = length(p - vec2(sin(a), -cos(a)) * r);
		put(c, knob_rim, (48.0 - k) / e + 0.5);
		put(c, knob, (39.0 - k) / e + 0.5);
	}
	COLOR = c;
}
