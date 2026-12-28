shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

// A crazed glaze. A distorted Voronoi edge follows the porcelain itself.
// The reverse and leather strap remain intact. Draw only on a split case.
varying vec3 local;
vec2 seed(vec2 id) {
	vec3 v = fract(id.xyx * vec3(.1031,.103,.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.xx+v.yz)*v.zy);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = (local.xy+local.z*vec2(.13,.21))*19.5;
	p += .035*sin(p.yx*24.) + .009*cos(p.xy*52.+p.yx*91.);
	vec2 cell = floor(p);
	vec2 offset = fract(p);
	vec2 pair = vec2(4.);
	for (int j=-1;j<2;j++) {
		for (int i=-1;i<2;i++) {
			vec2 delta = vec2(float(i),float(j));
			vec2 v = delta + .12 + .76*seed(cell+delta) - offset;
			float d = dot(v,v);
			pair = vec2(min(pair.x,d), min(pair.y,max(pair.x,d)));
		}
	}
	float edge = sqrt(pair.y)-sqrt(pair.x);
	float chip = 1.-smoothstep(.0,.08,edge);
	float core = 1.-smoothstep(.0,.032,edge);
	float show = smoothstep(.042,.077,local.z);
	vec3 gold = vec3(.97,.52,.245);
	ALBEDO = mix(vec3(.011),OUTPUT_IS_SRGB?gold:pow(gold,vec3(2.2)),core);
	ALPHA = chip*show;
}
