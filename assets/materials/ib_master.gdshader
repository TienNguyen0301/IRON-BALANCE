shader_type spatial;
// Vat lieu chung cua moi model: atlas 4x4 x mau dinh (do sang mat/canh + AO da nuong san).
// Mau dinh nhan ca vao emission de mat/pha le giu dung sac do tung model.
uniform sampler2D albedo_atlas : source_color, filter_linear_mipmap;
uniform sampler2D emission_atlas : source_color, filter_linear_mipmap;
uniform sampler2D orm_atlas : hint_default_white, filter_linear_mipmap;
uniform float emission_energy : hint_range(0.0, 8.0) = 1.6;

void fragment() {
	vec3 orm = texture(orm_atlas, UV).rgb;
	ALBEDO = texture(albedo_atlas, UV).rgb * COLOR.rgb;
	EMISSION = texture(emission_atlas, UV).rgb * COLOR.rgb * emission_energy;
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
}
