shader_type spatial;
render_mode cull_back;
// Mat san ve tay trai theo toa do that, lap kieu soi guong nen khong lo duong noi; vach ho toi dan xuong duoi.
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 deep_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 rock : source_color = vec4(0.3, 0.3, 0.3, 1.0);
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
	if (up.y > 0.5) {
		vec2 p = (world.xz + vec2(4.8, 40.8)) / tile;
		vec2 m = 1.0 - abs(mod(p, 2.0) - 1.0);
		vec2 w = p;
		ALBEDO = textureGrad(tex, m, dFdx(w), dFdy(w)).rgb * tint.rgb;
		ROUGHNESS = mix(0.95, 0.32, shine);
		SPECULAR = mix(0.2, 0.6, shine);
	} else {
		float d = clamp((top - world.y) / 2.6, 0.0, 1.0);
		float brick = step(0.08, fract(world.y * 1.6)) * 0.25 + 0.75;
		ALBEDO = mix(rock.rgb * brick, deep_color.rgb, d) * (1.0 - 0.3 * d);
		EMISSION = deep_color.rgb * d * 0.55;
		ROUGHNESS = 1.0;
	}
}
