shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// Convex cornea and optically recessed iris in one opaque draw. The radial
// coordinate stretches with the sphincter. The black aperture, its serrated
// rim and the reflected lights all share the same curved surface.
uniform sampler2D stroma : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float awake : hint_range(0.0,1.0) = 0.0;
uniform float opening : hint_range(0.1,0.8) = 0.42;
uniform float contraction : hint_range(0.0,1.0) = 0.0;
uniform float aperture : hint_range(0.0,1.1) = 1.0;
uniform float rotation_offset = 0.;
varying vec2 disc;
varying vec3 dome;

void vertex() {
	vec2 square = UV*2.-1.;
	disc = square*sqrt(1.-0.5*square.yx*square.yx);
	float angle = atan(disc.y,disc.x+.00001)+rotation_offset*TAU;
	float radius = 1.273+.0047*sin(13.*angle)+.0081*sin(3.*angle+.42);
	vec2 p = disc*radius;
	vec2 inverse_squared = 1./vec2(6.25,4.515625);
	float span = sqrt(max(1.-dot(p,p*inverse_squared),0.01));
	float bulge = .209;
	float depth = 1.375*span + .012 + bulge*(1.-dot(disc,disc));
	VERTEX = vec3(p,-depth);
	dome = normalize(vec3(1.375*p*inverse_squared/span+2.*bulge*p/(radius*radius),-1.));
	NORMAL = dome;
}

float window(vec2 p, vec2 extent, float feather) {
	vec2 blade = smoothstep(extent,extent+feather,abs(p));
	return (1.-blade.x)*(1.-blade.y);
}

void fragment() {
	vec3 n = normalize(dome);
	mat3 eye_to_view = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
	vec3 to_lens = normalize(transpose(eye_to_view)*VIEW);
	NORMAL = normalize(eye_to_view*n);
	vec3 incident = refract(-to_lens,n,0.727);
	vec2 seat = disc+incident.xy*(.104-.074*dot(disc,disc));
	float r = length(seat);
	float angle = atan(seat.y,seat.x+0.000001);
	float turn = angle/TAU+rotation_offset;
	float ripple = sin(angle*9.+.7)*.006+sin(angle*23.+.217)*.003;
	float width = opening*(1.+ripple+.013*seat.y);
	float feather = clamp(fwidth(r)*1.14,.001,.062);
	float depth = (r-width)/(1.-width);
	// A derivative at the polar seam would select the last mip.
	vec2 lookup = vec2(turn,clamp(depth,.004,.994));
	vec2 dx = dFdx(lookup);
	vec2 dy = dFdy(lookup);
	dx.x -= round(dx.x);
	dy.x -= round(dy.x);
	vec3 thread = textureGrad(stroma,lookup,dx,dy).rgb;
	float stroma_height = .76*thread.r+.24*thread.g;
	float striae = smoothstep(.074,.92,stroma_height);
	float collarette = (1.-smoothstep(.15,.83,depth))*(.53+.47*thread.g);
	vec3 green = mix(vec3(.103,.087,.067),vec3(.498,.546,.423),striae);
	vec3 amber = mix(vec3(.182,.091,.026),vec3(.801,.524,.245),striae);
	vec3 tissue = mix(green,amber,clamp(.062+collarette*.83+.49*(thread.g-.39),0.,1.));
	tissue *= 1.-.72*thread.b;
	float rim = smoothstep(.72,1.0,r+.069*(thread.g-.55));
	tissue = mix(tissue,vec3(.068,.063,.055),.83*rim);
	float membrane = smoothstep(width-feather,width+feather,r);
	tissue *= .38+.62*smoothstep(-.012,.067,depth);
	vec3 dye = mix(vec3(.010,.006,.009),tissue,membrane);
	// The occlusion follows both moving lid edges without a second shadow map.
	float span = sqrt(max(0.,1.-.255*disc.x*disc.x));
	float top = aperture*.879*span;
	float bottom = aperture*.681*span;
	float wet = smoothstep(-.18,.19,min(top-disc.y,bottom+disc.y));
	float shade = .47+.53*wet;
	float alive = .46+.54*awake;
	vec3 reflection = reflect(-to_lens,n);
	vec2 frame = reflection.xy-vec2(.306,.335)*(-reflection.z);
	frame.y += frame.x*.15+.31*frame.x*frame.x;
	frame.x += .47*frame.y*frame.y+.012*sin(25.*frame.y);
	// A curved fanlight with a missing vane and a narrow catch from its hood.
	vec2 arch = frame*vec2(.89,1.1);
	float vault = 1.-smoothstep(.119,.14,length(vec2(arch.x,max(0.,arch.y))));
	float vanes = smoothstep(.005,.019,abs(mod(arch.x+.021,.047)-.0235));
	float gap = 1.-window(arch-vec2(.054,.074),vec2(.018,.075),.027);
	float light = vault*vanes*gap*smoothstep(-.106,-.06,arch.y);
	light += (1.-smoothstep(.004,.016,abs(length(arch)-.155)))*smoothstep(.025,.081,arch.y)*.37;
	light += window(reflection.xy+vec2(.48,.07),vec2(.028,.145),.049)*.087;
	light *= smoothstep(.28,.62,-reflection.z);
	float gloss = pow(1.-max(0.,dot(to_lens,n)),4.);
	if (!OUTPUT_IS_SRGB) {
		dye = pow(max(dye,vec3(0.)),vec3(2.2));
	}
	ALBEDO = dye*shade*alive;
	EMISSION = dye*shade*(.081+awake*(.37+.41*contraction));
	EMISSION += (vec3(.402,.477,.505)*light+vec3(.096,.119,.13)*gloss)*(.24+.76*wet)*alive;
	ROUGHNESS = .116;
	SPECULAR = .54;
	CLEARCOAT = .61;
	CLEARCOAT_ROUGHNESS = .115;
}
