shader_type spatial;
// Finish is stored on the castings so a moving assembly needs a single
// surface. Colour includes the offline contact bake. Alpha is lamp power,
// UV2 the exposed metal fraction and roughness. UV is in local metres.
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D oxide : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 uv = UV * .63;
	vec3 wear = texture(oxide, uv).rgb;
	vec3 coat = texture(patina, uv).rgb;
	float grind = texture(oxide, uv*4.78+.17).b;
	float rust = (1.-smoothstep(.06,.68,wear.b)) * (.25+.75*grind);
	vec3 dye = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		dye = pow(max(dye,vec3(.0)),vec3(2.2));
	}
	float film = UV2.x*.34 + .094;
	float flake = smoothstep(.45,.88,rust) * (1.-step(.095,COLOR.a));
	vec3 scale = mix(vec3(1.), coat, film);
	ALBEDO = mix(dye * scale * (.91+.15*grind), coat*.43, .47*flake);
	AO = wear.r;
	AO_LIGHT_AFFECT = .58;
	METALLIC = UV2.x*(1.-.91*rust);
	ROUGHNESS = clamp(UV2.y+.24*rust+.15*(wear.g-.5)+.1*(grind-.5),.18,1.);
	NORMAL_MAP = texture(relief, uv).rgb;
	NORMAL_MAP_DEPTH = .085 + .17*UV2.x + .21*rust;
	EMISSION = dye*COLOR.a*COLOR.a*4.6;
}
