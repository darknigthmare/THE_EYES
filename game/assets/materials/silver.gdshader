shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Tarnished silver on the back of a plate. The unlit reflection is fed by
// the only secondary camera. Each surface keeps its own wear and highlights.
uniform sampler2D reflection : source_color, filter_linear, repeat_disable, hint_default_black;
uniform sampler2D decay : repeat_enable, filter_linear_mipmap;
uniform sampler2D pits : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec2 span = vec2(1.0);
uniform bool reflecting = false;
uniform float intact : hint_range(0.0,1.0) = 1.0;
uniform float distortion : hint_range(0.0,0.1) = 0.0;
uniform bool still = false;

void fragment() {
	vec2 st = UV * span;
	vec2 edge = min(UV,vec2(1.)-UV)*span;
	vec3 wear = texture(decay, st*.73).rgb;
	vec3 powder = texture(decay, st*3.48+vec2(.73,.41)).rgb;
	float eaten = smoothstep(.5,.91,1.-wear.b+.31*(powder.b-.5));
	float dark = 1.-smoothstep(.004,.07+eaten*.12,min(edge.x,edge.y));
	float blemish = clamp(.13*eaten + dark*(.56+.42*powder.g),0.,1.);
	vec3 relief = texture(pits, st*.45).xyz;
	vec2 shift = (relief.xy-.5)*vec2(.007,.005);
	float phase = still ? 0. : TIME;
	if (distortion>0.) {
		shift.x += distortion*sin(phase*4.2+UV.y*16.)*sin(UV.y*3.14159);
	}
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	float glass = (1.-.91*blemish)*intact;
	float strength = .76+.18*rim;
	vec3 plate = vec3(.022,.031,.034);
	if (OUTPUT_IS_SRGB) {
		plate = vec3(.099,.126,.137);
	}
	vec3 returned = vec3(0.);
	if (reflecting) {
		// Looking back from the other side of the plane reverses local X.
		returned = texture(reflection,vec2(1.-UV.x,UV.y)+shift).rgb;
	}
	ALBEDO = plate*mix(1.14,.42,glass) + vec3(.061,.039,.022)*blemish;
	ROUGHNESS = clamp(.15+.52*blemish+.07*wear.g+.19*(1.-intact),.13,.91);
	METALLIC = .81;
	NORMAL_MAP = relief;
	NORMAL_MAP_DEPTH = .031+.18*blemish;
	SPECULAR = reflecting ? .16 : .62;
	EMISSION = returned*vec3(.923,.984,.956)*strength*glass;
}
