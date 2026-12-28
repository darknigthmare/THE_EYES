shader_type spatial;
// Ribbed, smoked glass. Height comes from the real charge or alignment.
// The opaque outer face gets its own internal parallax, no screen read.
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float height = .36;
uniform float charge : hint_range(0.,1.) = 1.;
uniform bool portable = true;
varying float level;

void vertex() {
	level = VERTEX.y/height+.5;
}

void fragment() {
	vec2 uv = UV*vec2(2.,1.);
	vec3 grain = texture(patina,uv).rgb;
	vec3 flaw = texture(relief,uv).rgb;
	vec2 ray = vec2(dot(VIEW,TANGENT),dot(VIEW,BINORMAL));
	float axis = clamp(dot(NORMAL,VIEW),0.,1.);
	float fresnel = pow(1.-axis,2.1);
	vec2 offset = ray*.064 + (flaw.xy-.5)*.026;
	float dust = texture(patina,uv+offset).g;
	float seam = sin(TAU*24.*UV.x);
	float rib = seam*.5+.5;
	float border = smoothstep(.34,.52,abs(level-.5));
	float fill = 1.-smoothstep(charge-.018,charge+.015,level+.009*sin(2.*TAU*UV.x));
	float meniscus = 1.-smoothstep(.006,.026,abs(level-charge+.009*sin(2.*TAU*UV.x)));
	float wick = smoothstep(.72,.993,axis+offset.x*.04)*(1.-border);
	float smoke = .68+.32*smoothstep(.03,.46,.74*dust+grain.r*.52);
	float life = smoothstep(.0,.046,charge);
	float power = (.13+.91*fill+.24*meniscus)*life;
	vec3 tint = portable ? vec3(1.,.51,.19) : vec3(.68,.92,.79);
	vec3 core = mix(tint,vec3(1.,.91,.73),.52*wick);
	vec3 glow = core*(.59+.64*wick+.33*rib)*smoke*power*(1.-.86*border);
	vec3 reflected = reflect(-VIEW,NORMAL);
	float pane = (1.-smoothstep(.045,.072,abs(reflected.x+.319+.06*seam)))*smoothstep(.1,.6,reflected.z);
	float gloss = (.19*border+.67*pane+.34*fresnel+.066*grain.r)*(.42+.51*rib);
	glow += vec3(.61,.74,.72)*gloss;
	vec3 soot = vec3(.13,.21,.19)*(.51+grain.b+.37*rib);
	if (!OUTPUT_IS_SRGB) {
		glow = pow(glow,vec3(2.05));
		soot = pow(soot,vec3(2.2));
	} else {
		glow *= .85;
	}
	ALBEDO = soot;
	EMISSION = glow;
	METALLIC = .14;
	ROUGHNESS = .18+.27*border+.104*grain.r;
	NORMAL_MAP = flaw;
	NORMAL_MAP_DEPTH = .13;
}
