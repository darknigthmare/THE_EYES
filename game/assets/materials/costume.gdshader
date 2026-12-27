shader_type spatial;

// One opaque draw per character. Facial regions have separate UV islands
// and vertex tags. Bone weights, including lid closure, live on the mesh.
uniform sampler2D wear : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;

float fleck(vec2 cell) {
	vec3 v = fract(vec3(cell.xyx)*vec3(0.1031,0.1030,0.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

vec3 complexion(vec2 uv, vec3 tint, float depth, float identity, float pixel) {
	vec2 p = uv*200.;
	float age = step(3.5,identity);
	float front = 1.-smoothstep(-.086,-.05,depth);
	float x = abs(p.x);
	float y = p.y;
	// Hairs taper at the temples. The brow vertices themselves move.
	float arc = (x-32.)*.046;
	float line = 28.-6.4*arc*arc+2.25*arc+1.7*cos(identity);
	float edge = smoothstep(7.,16.,x)*(1.-smoothstep(45.,56.,x));
	float fibre = .65+.30*sin(x*6.8-y*2.7+3.*sin(x*1.6));
	float brow = smoothstep(.7,1.,1.-abs(y-line)*.074+fibre*.067+age*.07);
	tint *= 1.-front*edge*brow*(.56+fibre*.25);
	float fine = 1.-smoothstep(.3,1.3,pixel);
	float crow = exp(-.009*(x-48.)*(x-48.)-.006*(y-6.)*(y-6.));
	tint *= 1.-crow*front*max(0.,sin(y*2.6+.11*x))*.09;
	vec2 ij = p*.44+identity*14.;
	float spots = fleck(floor(ij));
	float dot_r = length(fract(ij)-vec2(.48,.52));
	float freckles = (1.-smoothstep(.035,.18,dot_r))*step(.82,spots);
	float stubble = smoothstep(16.,65.,-y)*age*(1.-smoothstep(-.07,-.04,depth));
	float pore = fleck(floor(p*2.36));
	// Windburn, folds and an uneven trace of dirt below one temple.
	float cheek = (x-42.)/21.;
	float patch_y = (y+12.+8.*sin(identity))/17.;
	float side = step(0.,p.x*cos(3.2*identity));
	float bruise = exp(-cheek*cheek-patch_y*patch_y)*side*front;
	tint *= 1.-bruise*vec3(.11,.235,.153);
	float wrinkle = (1.-smoothstep(.0,.56,abs(sin(y*.94+.08*x+.7*cos(.14*x)))));
	float folds = smoothstep(31.,44.,y)*(1.-smoothstep(51.,60.,y));
	tint *= 1.-folds*wrinkle*front*(.035+age*.092)*edge;
	tint *= 1.+fine*((pore-.5)*.093-.235*freckles-.28*stubble*step(.7,pore));
	return tint;
}

vec3 cornea(vec2 p, vec3 iris, float pixel) {
	float r = length(p);
	float angle = atan(p.y,p.x+.0001);
	float fibre = .145*sin(angle*57.+sin(r*6.))+.086*sin(133.*angle-.7*r);
	vec3 pigment = iris*(1.-.33*r+fibre*(1.-smoothstep(.03,.16,pixel)));
	pigment *= 1.-smoothstep(.79,1.,r)*.64;
	pigment = mix(vec3(.026,.019,.018),pigment,smoothstep(.48,.54,r));
	vec3 white = vec3(.75,.718,.67) * (1.-.19*smoothstep(1.,2.,r));
	vec3 eye = mix(pigment,white,smoothstep(.94,1.04,r));
	eye *= 1.-.30*smoothstep(.25,1.3,p.y);
	return eye;
}

void fragment() {
	vec3 dye = COLOR.rgb;
	vec3 stain = texture(wear,UV).rgb;
	vec3 normal_tex = texture(relief,UV).rgb;
	float pixel = length(fwidth(UV));
	float grain = smoothstep(.40,.53,UV2.x) * (1.-UV2.y);
	float rough = UV2.x;
	float spec = .44;
	float metal = UV2.y;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	SSS_STRENGTH = COLOR.a < .2 ? .18 : 0.;
#endif
	if (COLOR.a < .75) {
		metal = 0.;
		grain = 0.;
		if (COLOR.a < .2) {
			dye = complexion(UV,dye,UV2.x,UV2.y,pixel*200.);
			float tear = exp(-.14*length(vec2(abs(UV.x*200.)-30.,UV.y*200.-6.)));
			rough = .54-.18*tear+.045*(stain.r-.5);
			float oil = (1.-smoothstep(.02,.102,abs(UV.x)))*smoothstep(.04,.095,-UV2.x);
			rough -= .137*oil;
			grain = .19;
		} else if (COLOR.a < .42) {
			dye = cornea(UV,dye,pixel);
			spec = .79;
			rough = .14;
			// A soft box-shaped reflection moves with the corneal normal.
			vec3 reflected = reflect(-VIEW,NORMAL);
			float glint = smoothstep(.989,.999,dot(reflected,normalize(vec3(.32,.54,.88))));
			EMISSION = vec3(.84,.9,1.)*glint*.56;
		} else {
			float phase = UV.x*82.+1.3*sin(9.*UV.y+UV.x*3.);
			float strands = .14*sin(phase)+.112*sin(phase*2.61)+.084*cos(phase*1.21);
			dye *= 1.+strands*(1.-smoothstep(.03,.26,pixel))+.105*cos(UV.x*11.);
			rough = .57-.082*cos(phase*.4);
			spec = .175;
		}
	} else {
		float cloth = smoothstep(.72,.85,UV2.x);
		vec2 weave_uv = UV*640.;
		float weave = sin(weave_uv.x)*sin(weave_uv.y);
		float resolve = 1.-smoothstep(.8,3.,pixel*640.);
		dye *= 1.+.12*cloth*weave*resolve;
		rough += (stain.r-.6)*.07;
	}
	if (!OUTPUT_IS_SRGB) {
		dye = mix(dye/12.92,pow(max(vec3(.0),(dye+.055)/1.055),vec3(2.4)),step(vec3(.04045),dye));
	}
	ALBEDO = dye*mix(vec3(1.),stain,grain*.75);
	ROUGHNESS = clamp(rough,.0,1.);
	SPECULAR = spec;
	METALLIC = metal;
	NORMAL_MAP = normal_tex;
	NORMAL_MAP_DEPTH = grain*.16;
}
