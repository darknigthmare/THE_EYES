shader_type spatial;

// Local coordinates keep radial crypts glued to the iris as the Eye tracks.
uniform float awake : hint_range(0.0, 1.0) = 0.0;
uniform float contraction : hint_range(0.0, 1.0) = 0.0;
uniform vec3 pigment : source_color = vec3(0.52, 0.255, 0.091);
uniform vec3 amber : source_color = vec3(0.93, 0.58, 0.24);
uniform vec3 limbus : source_color = vec3(0.11, 0.047, 0.036);
varying vec2 disc;

void vertex() {
	disc = VERTEX.xy / 1.35;
}

float crypt_hash(vec2 x) {
	vec3 p = fract(vec3(x.xyx)*vec3(.1031,.103,.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

float crypts(vec2 xy) {
	vec2 cell = floor(xy);
	vec2 t = smoothstep(vec2(0.),vec2(1.),fract(xy));
	float a = mix(crypt_hash(cell),crypt_hash(cell+vec2(1.,0.)),t.x);
	float b = mix(crypt_hash(cell+vec2(0.,1.)),crypt_hash(cell+vec2(1.)),t.x);
	return mix(a,b,t.y);
}

void fragment() {
	float r = length(disc);
	float a = atan(disc.y, disc.x + 0.00001);
	float wave = r + 0.035 * sin(17.0 * a) + 0.025 * sin(43.0 * a + r * 9.0);
	float angle = a + 0.02 * sin(16.0 * wave) + 0.015 * sin(7.0 * a);
	float fibres = sin(51.0 * angle) * sin(37.0 * a + r * 4.0);
	float fine = sin(167.0 * angle + wave * 10.0) * (1.0 - smoothstep(0.009, 0.035, fwidth(a)));
	float band = 1.0 - smoothstep(0.025, 0.09, abs(wave - 0.55 + contraction * 0.075));
	// Circular coordinates keep the texture continuous across the -PI seam.
	vec2 ray = vec2(cos(angle),sin(angle));
	float radial = crypts(ray*(42.+wave*3.));
	float fleck = crypts(disc*32.+ray*36.);
	float detail = 1.-smoothstep(.006,.023,fwidth(r));
	float spokes = (radial-.5)*.51 + (fleck-.5)*.51*detail;
	float spoke = clamp(.31+.2*fibres+.09*fine+.23*band+spokes,0.,1.);
	float mask = (1.0 - smoothstep(0.82, 0.99, r)) * smoothstep(0.12, 0.35, r);
	vec3 tissue = mix(pigment, amber, spoke);
	float spots = smoothstep(.71,.91,fleck)*detail;
	tissue *= 1.-.78*spots;
	float fold = abs(sin(53.*wave+radial));
	float collarette = (1.-smoothstep(.026,.06,abs(wave-.51+.052*radial)));
	tissue *= 1.-(.075+.13*detail)*fold*fold-.29*collarette;
	tissue = mix(tissue,tissue*vec3(.52,.63,.64),smoothstep(.59,.98,r));
	ALBEDO = mix(limbus, tissue, mask) * (0.53 + 0.47 * awake);
	EMISSION = tissue * mask * awake * (0.23 + 0.58 * spoke + 0.36 * contraction);
	// A broad window reflection moves across the damp curved disc.
	vec3 refl = reflect(-VIEW,NORMAL);
	float pane = smoothstep(.982,.998,dot(refl,normalize(vec3(.24,.23,1.))));
	pane *= smoothstep(.009,.025,abs(refl.x-.24))*smoothstep(.004,.016,abs(refl.y-.22));
	EMISSION += vec3(.36,.39,.39)*pane*mask;
	ROUGHNESS = .129 + .06 * spoke;
	SPECULAR = 0.86;
}
