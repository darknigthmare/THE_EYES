shader_type spatial;

// Secondary UVs carry roughness and metalness. Vertex alpha separates skin
// and hair from sewn or rigid pieces. All parts stay opaque and depth-tested.
uniform sampler2D wear : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;

// Features follow the head UVs, including the weighted brows and eyelids.
vec3 complexion(vec2 uv, vec3 skin, float width) {
	float angle = (uv.x - 0.5) * TAU;
	float x = abs(sin(angle))*0.078;
	float y = uv.y/2.7;
	vec2 p = vec2(x-0.033, y-0.009);
	float taper = smoothstep(0.0,0.019,abs(p.x));
	float lid = p.y - p.x*0.067;
	float aperture = abs(lid) + 0.005*taper;
	float fade = (1.0-0.44*smoothstep(0.011,0.026,width)) * smoothstep(0.12,0.7,cos(angle));
	float socket = exp(-dot(p*vec2(44.0,69.0),p*vec2(44.0,69.0)));
	vec3 face = skin * (1.0-0.33*socket);
	float brow = abs(p.y-0.018 + p.x*p.x*10.0 - p.x*0.109);
	face *= 1.0 - 0.63*(1.0-smoothstep(0.0015,0.005,brow+0.003*taper))*(1.0-smoothstep(0.013,0.024,abs(p.x)));
	float socket_edge = (1.0-smoothstep(0.005,0.007,aperture))*(1.0-smoothstep(0.012,0.017,abs(p.x)));
	face *= 1.0 - 0.68*socket_edge;
	float iris = 1.0-smoothstep(0.0043,0.0059,length(p));
	vec3 eye = mix(vec3(0.57,0.54,0.48),vec3(0.11,0.085,0.07),iris);
	eye += 0.54*(1.0-smoothstep(0.0005,0.0014,length(p-vec2(0.001,0.0016))));
	face = mix(face,eye,0.9*socket_edge*(1.0-smoothstep(0.003,0.0052,aperture)));
	float nostril = length(vec2((x-0.008)*330.0,(y+0.033)*600.0));
	face *= 1.0-0.7*(1.0-smoothstep(0.6,1.4,nostril));
	float mouth = abs(y+0.059+4.0*x*x-0.0012*sin(x*206.0));
	float edge = 1.0-smoothstep(0.013,0.024,x);
	face *= mix(vec3(1.0),vec3(0.87,0.64,0.66),edge*(1.0-smoothstep(0.002,0.007,mouth)));
	face *= 1.0-0.69*edge*(1.0-smoothstep(0.0007,0.0024,mouth));
	return mix(skin,face,fade);
}

void fragment() {
	vec3 dye = COLOR.rgb;
	vec3 stain = texture(wear,UV).rgb;
	vec3 normal_tex = texture(relief,UV).rgb;
	vec2 footprint = fwidth(UV);
	float grain = smoothstep(0.40,0.53,UV2.x) * (1.0-UV2.y);
	float rough = UV2.x;
	if (COLOR.a < 0.75) {
		float hair = smoothstep(0.31,0.54,COLOR.a);
		float strands = sin(731.0*UV.x+17.0*sin(UV.y*8.0));
		float comb = 1.0-smoothstep(0.001,0.007,footprint.x);
		dye = complexion(UV,dye,footprint.x);
		dye *= 1.0+0.04*(stain.r-0.5)+hair*comb*strands*0.16;
		rough = mix(0.63,0.81,hair);
		grain = 0.09;
	} else {
		float cloth = smoothstep(0.72,0.85,UV2.x);
		vec2 weave_uv = UV*640.0;
		float weave = sin(weave_uv.x)*sin(weave_uv.y);
		float resolve = 1.0-smoothstep(0.8,3.0,length(footprint*640.0));
		dye *= 1.0+0.12*cloth*weave*resolve;
		rough += (stain.r-0.6)*0.07;
	}
	if (!OUTPUT_IS_SRGB) {
		dye = mix(dye/12.92,pow((dye+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),dye));
	}
	ALBEDO = dye*mix(vec3(1.0),stain,grain*0.75);
	ROUGHNESS = clamp(rough,0.0,1.0);
	METALLIC = UV2.y;
	NORMAL_MAP = normal_tex;
	NORMAL_MAP_DEPTH = grain*0.16;
}
