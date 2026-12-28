shader_type spatial;

// One opaque draw per character. Facial regions have separate UV islands
// and vertex tags. Bone weights, including lid closure, live on the mesh.
uniform sampler2D wear : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;

uniform bool view_model = false;
uniform bool witness = false;
uniform float sift : hint_range(0.0,1.0) = 0.0;
uniform float ash : hint_range(0.0,1.0) = 0.0;
uniform int finish = 0;
uniform bool clasp = false;
uniform float alarm : hint_range(0.0,1.0) = 0.0;
uniform float exertion : hint_range(0.0,1.0) = 0.0;
uniform float injury : hint_range(0.0,1.0) = 0.0;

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
	float fibre = fleck(floor(vec2(x*.85+y*.48, y*1.4)));
	float resolved = 1.-smoothstep(.42,1.27,pixel);
	float brow = smoothstep(.7,1.,1.-abs(y-line)*.074+fibre*.067+age*.07);
	tint *= 1.-front*edge*brow*(.6-.26*resolved+fibre*.12);
	float fine = 1.-smoothstep(.3,1.3,pixel);
	float crow = exp(-.009*(x-48.)*(x-48.)-.006*(y-6.)*(y-6.));
	tint *= 1.-crow*front*max(0.,sin(y*2.6+.11*x))*.09;
	vec2 ij = p*.44+identity*14.;
	float spots = fleck(floor(ij));
	float dot_r = length(fract(ij)-(.25+.5*vec2(spots,fleck(floor(ij)+4.))));
	float freckles = (1.-smoothstep(.035,.18,dot_r))*step(.82,spots);
	float stubble = smoothstep(16.,65.,-y)*age*(1.-smoothstep(-.07,-.04,depth));
	float pore = fleck(floor(p*2.36));
	// Windburn, folds and an uneven trace of dirt below one temple.
	float cheek = (x-42.)/21.;
	float patch_y = (y+12.+8.*sin(identity))/17.;
	float side = step(0.,p.x*cos(3.2*identity));
	float bruise = exp(-cheek*cheek-patch_y*patch_y)*side*front;
	// Dull, bloodless skin near the temples. Soot follows the cheekbone
	// and creeps into the hairline, it is not painted onto the teeth.
	float lid = exp(-.0052*(x-30.)*(x-30.)-.0105*(y-2.)*(y-2.))*front;
	tint *= 1.-lid*vec3(.18,.22,.13);
	tint *= 1.-bruise*(vec3(.19,.235,.16)+injury*vec3(.12,.28,.09));
	float heat = front*exp(-cheek*cheek-.003*(y+13.)*(y+13.));
	tint *= 1.+heat*exertion*vec3(.079,-.096,-.072);
	// Capillary colour under the nose, dry lips and short vertical fissures.
	float mouth = y+mix(53.,64.,age);
	float lips = (1.-smoothstep(3.,9.,abs(mouth)+x*.19))*front;
	float crack = smoothstep(.83,.99,sin(p.x*3.4+.85*sin(mouth*.76)+sin(p.x*.9)));
	tint *= 1.-lips*(vec3(.048,.012,.008)+.17*crack*resolved);
	float streak = x-41.-4.*sin(identity+y*.065);
	float grime = exp(-.013*streak*streak-.0018*(y+28.)*(y+28.))*front*side;
	float inner = texture(wear,uv*vec2(4.5,2.1)+identity*.15).r;
	grime *= smoothstep(.23,.77,inner*.78+pore*.22);
	tint *= 1.-vec3(.24,.205,.19)*grime;
	float cheek_fold = x-15.+.53*(y+26.);
	tint *= 1.-front*exp(-.099*cheek_fold*cheek_fold-.002*(y+43.)*(y+43.))*(.084+age*.061);
	tint = mix(tint,vec3(dot(tint,vec3(.24,.57,.19))),.105);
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
	float spokes = fleck(floor(vec2(82.*angle,2.*r)));
	vec3 pigment = iris*(.85-.24*r+(fibre+.22*(spokes-.5))*(1.-smoothstep(.03,.16,pixel)));
	pigment += vec3(.14,.07,.018)*exp(-72.*(r-.63)*(r-.63));
	pigment *= 1.-smoothstep(.79,1.,r)*.64;
	// Dilate the pupil inside the iris. The outer limbus never stretches.
	float pupil = .51+.16*alarm;
	pigment = mix(vec3(.026,.019,.018),pigment,smoothstep(pupil-.03,pupil+.03,r));
	float vessel = sin(p.y*18.+.8*sin(p.x*3.)+p.x*8.);
	vec3 white = vec3(.54,.485,.435) * (1.-.35*smoothstep(1.,2.,r));
	white *= 1.-vec3(.01,.22,.22)*smoothstep(1.,1.95,r)*smoothstep(.88,.996,vessel);
	vec3 eye = mix(pigment,white,smoothstep(.94,1.04,r));
	eye *= 1.-.61*smoothstep(-.4,.91,p.y);
	eye *= .58+.42*(1.-smoothstep(.88,1.8,abs(p.x)));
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
			// A thin wet margin follows the lower lid. Increased wetness
			// changes the specular response, never the light in the room.
			vec2 lower = vec2(abs(UV.x*200.)-30.,UV.y*200.-3.);
			float rim = exp(-.005*lower.x*lower.x-.36*lower.y*lower.y);
			rough = .54-.18*tear+.045*(stain.r-.5)-(.07+.095*alarm)*rim;
			spec += (.14+.18*alarm)*rim;
			float oil = (1.-smoothstep(.02,.095,abs(UV.x)))*smoothstep(.04,.095,-UV2.x);
			vec2 mm = UV*200.;
			float path = mm.x-(30.+3.*sin(UV2.y))*sign(cos(3.2*UV2.y))+.18*mm.y+sin(.22*mm.y);
			float run = exp(-1.6*path*path)*(1.-smoothstep(2.,6.,mm.y))*smoothstep(-36.,-1.,mm.y);
			float damp = smoothstep(.04,.081,-UV2.x)*exertion;
			float water = damp*max(run,smoothstep(.46,.79,stain.r)*.49);
			rough -= .067*oil+.24*water;
			spec += .24*water;
			dye *= 1.-.118*water;
			normal_tex = texture(relief,UV*3.75).rgb;
			grain = .23;
		} else if (COLOR.a < .42) {
			dye = cornea(UV,dye,pixel);
			spec = .79;
			rough = .14;
			// A soft box-shaped reflection moves with the corneal normal.
			vec3 reflected = reflect(-VIEW,NORMAL);
			float glint = smoothstep(.978,.999,dot(reflected,normalize(vec3(.32,.54,.88))));
			vec2 wet = (UV-vec2(-.37,.32))*vec2(.83,1.27);
			glint += 1.-smoothstep(.055,.185,length(wet));
			glint += .39*(1.-smoothstep(.018,.083,length(UV-vec2(-.165,.345))));
			EMISSION = vec3(.84,.9,1.)*glint*.34;
		} else {
			float phase = UV.x*92.+2.7*sin(9.*UV.y+UV.x*3.)+1.6*sin(UV.x*93.);
			float strands = .105*sin(phase)+.079*sin(phase*2.61)+.071*cos(phase*1.21);
			dye *= 1.+strands*(1.-smoothstep(.03,.26,pixel))+.105*cos(UV.x*11.);
			rough = .56-.065*cos(phase*.4)-.081*exertion;
			dye *= .88-.19*smoothstep(.63,1.,UV.y);
			spec = .148;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			ANISOTROPY = .57;
			ANISOTROPY_FLOW = vec2(0.,1.);
#endif
		}
	} else {
		if (COLOR.a < .87) {
			if (finish == 1) { dye = vec3(.79,.74,.57); }
			if (finish == 2) { dye = vec3(.26,.64,.52); }
			if (finish == 3) { dye = vec3(.57,.4,.51); }
			if (clasp) {
				EMISSION = dye*1.54;
			}
		} else if (COLOR.a < .96) {
			float seam = 1.-smoothstep(.0008,.0023,abs(abs(UV.x)-.034));
			float dash = smoothstep(.18,.36,fract(UV.y*67.));
			dye += vec3(.19,.16,.122)*seam*dash*(1.-smoothstep(.004,.016,pixel));
			dye *= 1.-.34*smoothstep(.03,.041,abs(UV.x));
		}
		float cloth = smoothstep(.72,.85,UV2.x);
		vec2 weave_uv = UV*640.;
		float weave = sin(weave_uv.x)*sin(weave_uv.y);
		float resolve = 1.-smoothstep(.8,3.,pixel*640.);
		dye *= 1.+.12*cloth*weave*resolve;
		rough += (stain.r-.6)*.07;
		float grime = texture(wear,UV*vec2(4.5,1.8)+vec2(.1,.3)).g;
		float seam = sin(414.*UV.x+2.7*sin(31.*UV.y));
		dye *= 1.-cloth*(.19*smoothstep(.36,.74,grime)+.065*seam*resolve);
		float damp = cloth*exertion*smoothstep(.34,.7,stain.g);
		dye *= 1.-.27*damp;
		rough -= .14*damp;
		spec -= .08*cloth;
		dye *= 1.-metal*.36*smoothstep(.42,.71,grime);
	}
	if (!OUTPUT_IS_SRGB) {
		dye = mix(dye/12.92,pow(max(vec3(.0),(dye+.055)/1.055),vec3(2.4)),step(vec3(.04045),dye));
	}
	ALBEDO = dye*mix(vec3(1.),stain,grain*.75);
	if (witness) {
		// Spatially stable ash print, independent of the frame counter.
		vec3 deposit = texture(wear,UV*vec2(2.7,1.9)+vec2(.13,.25)).rgb;
		float trace = smoothstep(.16,.78,deposit.r+.15*deposit.g-.11*deposit.b);
		float grey = dot(ALBEDO,vec3(.299,.587,.114));
		float crack = smoothstep(.06,.42,abs(deposit.r-deposit.b));
		float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
		ALBEDO = mix(ALBEDO,vec3(.57,.53,.42)*(.043+grey),.63+.37*ash);
		ALBEDO *= mix(1.,.04+.61*trace,ash);
		EMISSION += vec3(.54,.47,.38)*(.017*rim+ash*(.024+.14*trace+.05*rim))*(1.-crack);
		ALBEDO *= 1.0-smoothstep(trace-.24,trace+.24,sift)*.94;
	}
	if (view_model) {
		// Floor bounce, restricted to first-person fabric. No world light.
		EMISSION = dye*vec3(.54,.65,.67)*(.62+.38*max(0.,NORMAL.y))+.037*vec3(.37,.69,.64)*max(0.,NORMAL.y);
	}
	ROUGHNESS = clamp(rough,.0,1.);
	SPECULAR = spec;
	METALLIC = metal;
	NORMAL_MAP = normal_tex;
	NORMAL_MAP_DEPTH = grain*.16;
}
