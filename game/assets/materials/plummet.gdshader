shader_type spatial;
render_mode specular_schlick_ggx;

// The sounding piece has a notched brass equator. The iron tester has
// twin bands and a stack of three inlaid ceramic dots at each pole.
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D cuts : hint_normal, repeat_enable, filter_linear_mipmap;
uniform bool probe = false;
varying vec3 axis;

void vertex() {
	axis = normalize(VERTEX);
}

void fragment() {
	vec3 n = normalize(axis);
	vec2 uv = UV*vec2(2.,1.)+.017*n.xy;
	vec3 wear = texture(patina,uv).rgb;
	vec3 grain = texture(cuts,uv*1.72).rgb;
	float rough = smoothstep(.18,.69,wear.r+.2*grain.y);
	float pitch = clamp(fwidth(n.y),.004,.089);
	float seam = abs(abs(n.y)-(probe ? .281 : .0));
	float cut = 1.-smoothstep(.069,.069+pitch,seam);
	float rim = 1.-smoothstep(.009,.009+pitch,abs(seam-.09));
	float ticks = (1.-smoothstep(.11,.31,abs(sin(UV.x*96.*PI))))*cut;
	float mould = 1.-smoothstep(.009,.023+pitch,abs(abs(n.y)-.671));
	float polar = length(n.xz);
	float port = 1.-smoothstep(.21,.21+pitch,polar);
	float border = 1.-smoothstep(.018,.021+pitch,abs(polar-.24));
	vec3 core = mix(vec3(.381,.252,.117),vec3(.723,.541,.281),rough);
	if (probe) { core = mix(vec3(.124,.143,.163),vec3(.47,.523,.523),rough); }
	vec3 brass = vec3(.79,.612,.337)*(.72+.38*wear.r);
	vec3 dye = mix(core,vec3(.18,.109,.066),.42*cut+.31*wear.b);
	dye = mix(dye,brass,max(mould,max(rim,border)));
	dye *= 1.-.78*ticks;
	dye = mix(dye,vec3(.065,.049,.043),port);
	float insert = 0.;
	if (probe) {
		insert = 1.-smoothstep(.037,.045+pitch,length(vec2(n.x,n.y)));
		insert = max(insert,1.-smoothstep(.037,.045+pitch,length(vec2(abs(n.x)-.147,n.y))));
		dye = mix(dye,vec3(.89,.816,.693),insert);
	}
	float gloss = pow(max(0.,dot(NORMAL,normalize(vec3(-.563,.49,.665)))),31.);
	gloss += .36*pow(max(0.,dot(NORMAL,normalize(vec3(.53,.19,.84)))),14.);
	float edge = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	vec3 lift = vec3(.51,.594,.596)*(.17*edge+.41*gloss)*(.74+.45*grain.x);
	if (!OUTPUT_IS_SRGB) {
		dye = pow(max(dye,vec3(0.)),vec3(2.2));
		lift *= .41;
	}
	ALBEDO = dye;
	ROUGHNESS = .27+.21*(1.-rough)+.11*ticks;
	SPECULAR = .54;
	METALLIC = .92-.67*insert;
	NORMAL_MAP = grain;
	NORMAL_MAP_DEPTH = .36;
	EMISSION = dye*(.44+.18*NORMAL.y+.19*rough)+lift;
}
