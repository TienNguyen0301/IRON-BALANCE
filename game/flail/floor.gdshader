shader_type spatial;
render_mode cull_back;
// Mat san ve tay trai theo toa do that, lap kieu soi guong nen khong lo duong noi; vach ho toi dan xuong duoi.
// Tuong dung chung shader nay: ground.a = 1 thi mat tren nghieng ve mau dat cua vung, co vien gach sang o mep.
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 deep_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 rock : source_color = vec4(0.3, 0.3, 0.3, 1.0);
uniform vec4 ground = vec4(0.0);
uniform float top = 1.6;
uniform float shine = 0.0;
uniform float tile = 4.8;
varying vec3 world;
varying vec3 up;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

void fragment() {
	vec2 gap = min(UV, UV2 - UV);                 // con cach mep khoi bao xa
	if (up.y > 0.5) {
		vec2 p = (world.xz + vec2(4.8, 144.0)) / tile;
		vec2 m = 1.0 - abs(mod(p, 2.0) - 1.0);
		vec3 c = textureGrad(tex, m, dFdx(p), dFdy(p)).rgb * tint.rgb;
		if (ground.a > 0.5) {
			float d = min(gap.x, gap.y);
			c = mix(c * 0.42, pow(ground.rgb, vec3(2.2)) * 1.25, 0.72);
			c *= 0.72 + 0.28 * smoothstep(0.1, 1.2, d);
			c = mix(rock.rgb * 1.55, c, smoothstep(0.17, 0.20, d));
			c *= 1.0 - 0.45 * (smoothstep(0.19, 0.21, d) - smoothstep(0.21, 0.30, d));
		}
		ALBEDO = c;
		ROUGHNESS = mix(0.95, 0.32, shine);
		SPECULAR = mix(0.2, 0.6, shine);
	} else if (ground.a > 0.5) {
		float row = floor(UV.y / 0.36);
		vec2 q = vec2(fract((UV.x + row * 0.42) / 0.84), fract(UV.y / 0.36));
		float line = step(0.05, q.x) * step(0.10, q.y);
		float tone = 0.86 + 0.14 * fract(sin(dot(vec2(floor((UV.x + row * 0.42) / 0.84), row), vec2(12.9, 78.2))) * 43758.5);
		ALBEDO = rock.rgb * tone * mix(0.5, 1.0, line) * mix(1.15, 0.62, UV.y / UV2.y);
		ROUGHNESS = 1.0;
	} else {
		float d = clamp((top - world.y) / 2.6, 0.0, 1.0);
		float brick = step(0.08, fract(world.y * 1.6)) * 0.25 + 0.75;
		ALBEDO = mix(rock.rgb * brick, deep_color.rgb, d) * (1.0 - 0.3 * d);
		EMISSION = deep_color.rgb * d * 0.55;
		ROUGHNESS = 1.0;
	}
}
