shader_type spatial;

uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 grain;
varying float seed;

void vertex() {
	// Timber grain stays aligned to each individual board as it tumbles.
	grain = VERTEX;
	seed = fract(sin(float(INSTANCE_ID)*1.61+2.)*341.);
}

void fragment() {
	vec2 p = grain.xy;
	vec2 knot = (p-vec2(seed*.86-.43,.31*sin(32.*seed)))*vec2(4.5,1.3);
	float d = length(knot);
	float swell = exp(-d*4.5);
	vec2 uv = vec2(p.x*.87,p.y*1.89+seed*3.);
	uv.y += .14*sin(uv.x*6.+seed*10.)+.047*cos(uv.x*14.+seed)+knot.y*swell*3.;
	float heart = texture(bark,uv*.45).g;
	float vein = texture(bark,uv*vec2(.45,3.8)).r;
	float ash = texture(bark,p*vec2(3.21,.95)+seed*4.).g;
	float edge = smoothstep(.31,.5,abs(p.y));
	float ring = swell*(.63+.37*sin(d*60.));
	vec3 wood = mix(vec3(.175,.121,.092),vec3(.394,.311,.217),seed);
	wood *= .54+.43*heart+.49*vein+.27*ash-.46*ring-.29*edge;
	wood *= 1.-.23*smoothstep(.03,.065,abs(grain.z));
	if (!OUTPUT_IS_SRGB) {
		wood = pow(wood,vec3(2.2));
	}
	ALBEDO = wood;
	ROUGHNESS = .67+.26*vein;
}
