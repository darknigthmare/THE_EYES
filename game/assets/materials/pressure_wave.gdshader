shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Local metres along the floor. The two lips of a compression front keep
// their separation across the room. A false return only has a single lip.
uniform float travel : hint_range(0.0,1.0);
uniform float side;
uniform float shield;
uniform bool armed;
uniform bool imitation;
uniform bool quiet;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
varying vec2 p;

void vertex() {
	p = VERTEX.xz;
}

void fragment() {
	float x = p.x;
	float radius = (x - side*5.85)*0.084;
	float apron = mix(-6.8, .15, travel);
	float z = p.y-apron+radius*radius*(1.-travel)*.61;
	float grit = texture(patina, p*vec2(.21, .19)).g;
	float line = z+(grit-.5)*.064;
	float w = max(.019,.79*fwidth(line));
	float lead = 1.-smoothstep(.021,.021+w,abs(line));
	float paired = 1.-smoothstep(.016,.016+w,abs(line+.27));
	float lip = max(lead,imitation ? .0 : paired);
	float dust = smoothstep(-.91,-.26,line)*(1.-smoothstep(-.18,.13,line));
	float shadow = step(abs(x-shield),1.41)*smoothstep(-1.18,-1.11,p.y);
	float pressure = quiet ? .32 : mix(.14,.37,grit);
	float strength = mix(.48,.98,smoothstep(.03,.81,travel));
	vec3 pigment = armed ? vec3(.91,.65,.41) : vec3(.46,.59,.56);
	ALBEDO = mix(pigment*.48,pigment,lip);
	ALPHA = clamp((lip+.86*dust*pressure)*strength*(1.-shadow),0.,1.);
}
