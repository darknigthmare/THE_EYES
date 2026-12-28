shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

// Integrate the volume in a unit cube. The source and camera coordinates
// stay in object space so the hand-held copy has the same glow at any size.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float time_s = 0.;
uniform float ash : hint_range(0.,1.) = 0.;
uniform bool smoke = false;
varying vec3 entry;
varying flat vec3 eye;

void vertex() {
	entry = VERTEX;
	eye = (inverse(MODELVIEW_MATRIX)*vec4(0.,0.,0.,1.)).xyz;
}

void fragment() {
	vec3 d = normalize(entry-eye);
	vec3 span = (.5-sign(d)*entry)/max(abs(d),vec3(.0001));
	vec3 step_v = d*min(span.x,min(span.y,span.z))/12.;
	vec3 p = entry+.5*step_v;
	float density = 0.;
	float heat = 0.;
	vec2 noise_flow = vec2(time_s*.012,-time_s*.68);
	for (int i=0;i<12;i++){
		float h = p.y+.5;
		vec2 uv = vec2(p.x+p.z*.71,p.y-p.z*.47);
		float noise = textureLod(grain,uv*.86+noise_flow,2.).r;
		float split = textureLod(grain,uv.yx*1.72+noise_flow.yx,3.).g;
		vec2 drift = vec2(sin(h*6.-time_s*3.),sin(h*8.+time_s*2.7));
		vec2 axis = p.xz+.072*drift*h+.11*(vec2(noise,split)-.42)*h;
		float r = length(axis);
		float width = max(.01,(1.-h)*(.239+noise*.35)-split*.067);
		float flame = (1.-smoothstep(.0,width,r))*smoothstep(0.,.1,h)*(1.-smoothstep(.58,1.,h));
		float puff = (1.-smoothstep(.02,.22+ash*.21,r))*(.64*split+noise);
		density += smoke ? puff*smoothstep(.04,.31,h)*(1.-smoothstep(.6,.99,h)) : flame;
		heat += flame*(1.-h);
		p += step_v;
	}
	float k = length(step_v)*12.;
	float core = smoothstep(.16,2.1,heat*k);
	vec3 hue = mix(vec3(1.,.092,.007),vec3(1.,.716,.26),core);
	hue = mix(hue,vec3(1.,.94,.76),smoothstep(2.31,3.8,heat*k));
	ALBEDO = smoke ? vec3(.23,.215,.197)*(.59+ash*.41) : hue*(1.15+.91*core);
	ALPHA = (1.-exp(-density*k*.93))*(smoke ? .78*(1.-ash) : .98);
}
