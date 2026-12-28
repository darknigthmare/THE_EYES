shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// A slab in world space above the roof. Both the main and the silver
// cameras trace the same volume. Empty samples skip the lighting fetch.
uniform sampler3D field : repeat_enable, filter_linear;
uniform vec3 direction = vec3(.32,.54,-.74);
uniform vec2 drift;
uniform float cover = .56;
uniform float day = .0;
uniform float dusk = .0;
uniform float shower = .0;
uniform int steps = 9;
varying vec3 entry;

void vertex() {
	entry = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float moisture(vec3 p) {
	vec3 q = p*vec3(.012,.028,.012);
	q.xz += drift;
	float core = texture(field,q).r;
	float detail = texture(field,q*2.997 + vec3(.27,.73,.147)).r;
	return core+.32*(detail-.5);
}

void fragment() {
	vec3 ray = normalize(entry-CAMERA_POSITION_WORLD);
	float up = max(.08,ray.y);
	float stride = 19./(float(steps)*up);
	vec3 point = entry+ray*stride*.5;
	float alignment = clamp(dot(ray,direction),0.,1.);
	float scatter = .21+.49*pow(alignment,6.)+1.12*pow(alignment,62.);
	float transmittance = 1.;
	vec3 light = vec3(0.);
	vec3 sky = mix(vec3(.026,.041,.069),vec3(.42,.49,.539),day);
	vec3 silver = mix(vec3(.097,.139,.197),vec3(.81,.825,.81),day);
	silver = mix(silver,vec3(.76,.419,.247),.6*dusk);
	float threshold = .66-cover*.305;
	for(int i=0;i<16;++i) {
		if (i>=steps || transmittance<.031) {
			break;
		}
		float h = (float(i)+.5)/float(steps);
		float edge = smoothstep(.0,.24,h)*(1.-smoothstep(.59,1.,h));
		float mass = max(moisture(point)-threshold-.114*(1.-edge),0.)*edge;
		if (mass>.002) {
			float roof = max(moisture(point+direction*4.32)-threshold,.0);
			float direct = exp(-7.3*roof)*(1.-.54*shower);
			float opacity = 1.-exp(-mass*stride*(.64+.47*shower));
			vec3 tint = sky*mix(.31,.77,h)+silver*direct*scatter;
			light += transmittance*opacity*tint;
			transmittance *= 1.-opacity;
		}
		point += ray*stride;
	}
	float alpha = 1.-transmittance;
	vec3 colour = light/max(alpha,.001);
	ALBEDO = OUTPUT_IS_SRGB ? pow(colour,vec3(1./2.2)) : colour;
	ALPHA = alpha*smoothstep(.096,.29,up);
}
