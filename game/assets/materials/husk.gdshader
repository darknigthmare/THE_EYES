shader_type spatial;
render_mode cull_disabled;

uniform sampler2D tissue : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform int surface = 0;
uniform vec3 trail;
varying float offset;

void vertex() {
	offset = fract(float(INSTANCE_ID)*.792734);
	if (surface == 0) {
		// Flared joints, tendons and asymmetric ridges along the shaft.
		float r = VERTEX.y;
		float bulge = 1.+.21*r+.08*cos(r*8.+offset*25.)+.048*sin(UV.x*31.+4.*r);
		VERTEX.xz *= bulge;
		VERTEX.x += .093*(1.-r*r)*sin(offset*18.+r*3.);
	} else if (surface == 2) {
		VERTEX += trail*smoothstep(.04,1.,UV.y);
	} else if (surface == 4) {
		// The tilted ventricle narrows to the apex and forks at the base.
		float r = VERTEX.y;
		VERTEX.xz *= .91+.31*r+.076*sin(VERTEX.x*11.+2.*r);
		VERTEX.x += .17*r*r;
		VERTEX.y -= .21*(1.-smoothstep(.0,.4,abs(VERTEX.x)))*max(0.,r);
	}
}

void fragment() {
	vec2 uv = UV * vec2(.73,.41) + vec2(offset,offset*.37);
	if (surface == 1 || surface == 5) {
		uv = UV*vec2(.73,.84);
	}
	// Cross the grain of the two samples so the entire body does not
	// inherit the vertical streaks on the iron walls.
	vec3 rust = texture(tissue,uv).rgb;
	vec3 tint = COLOR.rgb;
	float gloss = smoothstep(.16,.39,rust.g);
	vec2 spun = mat2(vec2(.73,.68),vec2(-.68,.73))*uv;
	float stain = texture(tissue,spun*2.37).g;
	float fine = texture(tissue,spun*7.37).g;
	float grain = .53*rust.g+.31*stain+.16*fine;
	if (surface == 1) {
		// Fissures, mineral tracks and recessed sockets on the plaster casts.
		float split = sin(UV.x*41.+3.*sin(UV.y*19.)+1.33*stain+.82*fine);
		float chip = 1.-smoothstep(.015,.102,abs(split));
		float soot = smoothstep(.51,.81,stain);
		tint *= 1.-.69*chip*soot;
		tint *= .52+.84*grain;
		float oxide = smoothstep(.31,.61,grain);
		tint *= mix(vec3(.82,.83,.88),vec3(1.,.96,.89),oxide);
	} else if (surface == 2 || surface == 3) {
		float tear = sin(107.*UV.x+2.4*sin(UV.y*9.));
		tint *= .59+.54*stain+.14*fine;
		tint *= 1.-.21*pow(abs(tear),16.)*(1.-smoothstep(.012,.05,fwidth(UV.x)));
	} else if (surface == 4) {
		float tube = sin(UV.x*30.+1.78*sin(UV.y*5.)+.77*stain);
		float vein = (1.-smoothstep(.026,.11,abs(tube)))*smoothstep(.08,.51,UV.y);
		tint = mix(vec3(.13,.027,.037),vec3(.69,.205,.117),grain);
		tint *= 1.-vein*.73;
		EMISSION = vec3(.38,.041,.013)*(.15+.73*grain)*(1.-vein*.83);
	} else {
		tint *= .51+.80*grain+.18*fine;
	}
	if (!OUTPUT_IS_SRGB) {
		tint = pow(tint,vec3(2.2));
	}
	ALBEDO = tint * (.72+.27*rust+.25*stain);
	ROUGHNESS = surface == 2 ? .91 : (surface == 4 ? .22 : mix(.47,.81,gloss));
	SPECULAR = surface == 2 ? .22 : .39;
	NORMAL_MAP = texture(relief,spun*2.11).rgb;
	NORMAL_MAP_DEPTH = .39;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	SSS_STRENGTH = surface == 5 ? .34 : (surface == 0 || surface == 4 ? .12*(1.-gloss) : 0.);
#endif
}
