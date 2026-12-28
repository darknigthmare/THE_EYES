shader_type spatial;
// Three physical spouts project into the bowl. A single damped wave
// displaces the reflected highlight after a deposit.
uniform sampler2D stain : repeat_enable, filter_linear_mipmap;
uniform float age = 3.0;
uniform float source = 0.0;
uniform sampler2D reflection : source_color, filter_linear, repeat_disable, hint_default_black;
uniform bool reflecting = false;
uniform bool still = false;

void fragment() {
	vec2 position = (UV-.5)*1.396;
	if (dot(position,position)>.698*.698) discard;
	vec2 offset = position-vec2(source,.037);
	float radius = length(offset);
	float delay = age-radius*1.77;
	float trail = max(0.,1.-1.4*delay)*smoothstep(0.,.07,delay);
	float ripples = sin(delay*49.)*trail;
	vec3 wear = texture(stain,position*.78).rgb;
	float edge = smoothstep(.604,.682,length(position));
	ALBEDO = mix(vec3(.013,.029,.026),vec3(.28,.164,.073),edge*.56*wear.g);
	ROUGHNESS = .102 + wear.g*.056 + edge*.25;
	SPECULAR = .79;
	vec2 slope = .21*ripples*offset/max(radius,.001);
	if (reflecting) {
		vec2 shift = still ? vec2(0.) : slope.xy*.14;
		vec3 reflected = texture(reflection,vec2(1.-UV.x,UV.y)+shift).rgb;
		float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
		EMISSION = reflected*(.3+.57*rim)*(1.-edge*.61);
	}
	NORMAL_MAP = vec3(.5+slope+.017*(wear.gb-.5),1.);
}
