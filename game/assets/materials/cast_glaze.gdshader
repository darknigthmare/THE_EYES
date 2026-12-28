shader_type spatial;
// Crazing in old biscuit porcelain. Thin dark lines retain more dirt where
// the glaze has pooled. Use the same mask coordinates at every detail level.
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

vec2 seed_point(vec2 cell) {
	vec3 v = fract(vec3(cell.xyx) * vec3(0.1031,0.1030,0.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.xx + v.yz)*v.zy);
}

float seam(vec2 cells) {
	vec2 gap = vec2(5.0);
	for (int x=-1; x<=1; ++x) {
		for (int y=-1; y<=1; ++y) {
			vec2 cell = vec2(float(x),float(y))+floor(cells);
			vec2 d = cell+.16+.68*seed_point(cell)-cells;
			float a = dot(d,d);
			gap.y = min(gap.y,max(gap.x,a));
			gap.x = min(a,gap.x);
		}
	}
	return gap.y-gap.x;
}

void fragment() {
	vec2 uv = UV+vec2(.31,.43);
	vec3 stain = texture(patina,uv).rgb;
	vec3 grain = texture(patina,uv*4.31).rgb;
	vec2 cells = uv*9.4+.22*stain.gr+.087*grain.gr;
	float thin = 1.-smoothstep(.006,.041,seam(cells));
	float resolved = 1.-smoothstep(.06,.32,length(fwidth(cells)));
	float cracks = thin*resolved*smoothstep(.22,.6,stain.r);
	vec3 dye = mix(COLOR.rgb,vec3(.75,.72,.64),.33);
	float hollows = 1.-smoothstep(.05,.56,COLOR.r);
	float tears = (1.-smoothstep(.002,.013,abs(abs(local_point.x)-.046))) *
		(1.-smoothstep(-.044,.013,local_point.y)) * (1.-smoothstep(-.086,-.031,local_point.z));
	dye *= vec3(.91,.934,.913)*(.85+.16*stain.r+.12*grain.g);
	dye *= 1.-.77*hollows;
	dye = mix(dye,vec3(.091,.059,.046),clamp(.65*cracks+tears*.55*grain.r,0.,.9));
	if (!OUTPUT_IS_SRGB) { dye = pow(max(dye,vec3(0.)),vec3(2.2)); }
	ALBEDO = dye;
	ROUGHNESS = clamp(.28+stain.r*.25+cracks*.49+hollows*.31,0.,1.);
	SPECULAR = .54;
	NORMAL_MAP = texture(relief,uv).rgb;
	NORMAL_MAP_DEPTH = .13+.17*cracks;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	SSS_STRENGTH = .18*(1.-hollows);
#endif
}
