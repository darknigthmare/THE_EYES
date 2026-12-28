shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// Both surfaces run from the same wet seam to the rim of the mechanical
// cup. Latitude stretches during a blink. The horizontal cant is shared.
uniform sampler2D hide : filter_linear_mipmap, repeat_disable;
uniform float side = 1.;
uniform float aperture : hint_range(0.0,1.1) = 1.;
uniform float phase = 0.;
uniform float effort = 0.;
varying mat3 frame;

vec3 shell(vec2 uv) {
	float lon = (uv.x-.5)*PI*side;
	float span = max(0.,cos(lon));
	float corner = sin(lon);
	float shut = -.057+.068*corner-.032*cos(3.*lon+.27)+.013*sin(9.*lon+phase);
	float lift = (side>0. ? .675 : .36)*(.45+.55*span)-.026*corner;
	float seam = shut+side*(aperture*lift-.011);
	float t = uv.y;
	float lat = mix(seam,side*1.72,t);
	vec3 axes = vec3(2.559,2.212,1.433);
	vec3 n = vec3(corner,span*sin(lat),-span*cos(lat));
	vec3 normal = normalize(n/axes);
	vec3 pos = axes*n;
	float margin = exp(-pow(abs((t-.036)*33.),2.));
	float crease = exp(-pow(abs((t-.121-.011*sin(lon*4.))*22.),2.));
	float fold = .016*sin(34.*t+.85*sin(5.*lon)+phase)+.013*sin(71.*t+1.9*span+phase);
	float brow = smoothstep(.081,.32,t)*(1.-smoothstep(.51,.89,t));
	float meat = .172*brow+.072*smoothstep(.03,.176,t)+.038*margin-.029*crease+fold*brow;
	// Follow the convex cornea all the way down instead of cutting through it.
	float bulge = .209*max(0.,1.-dot(pos.xy,pos.xy)/1.620529);
	pos.z -= bulge+.053*span*(1.-smoothstep(.2,.82,t));
	pos += normal*span*meat;
	return pos;
}

void vertex() {
	VERTEX = shell(UV);
	vec3 tangent = normalize(shell(UV+vec2(.00065,0.))-shell(UV-vec2(.00065,0.)));
	vec3 up = shell(UV+vec2(.0,.00062))-shell(UV-vec2(.0,.00062));
	vec3 n = normalize(cross(up,tangent)+vec3(0.,0.,-.000003));
	vec3 v = normalize(cross(tangent,n));
	if (COLOR.a<.5) {
		// Indexed triangular hairs. UV anchors each root to this very
		// sample of the moving seam, UV2 moves along and around the stem.
		float t = UV2.x;
		float twist = COLOR.b-.5;
		float angle = UV2.y*TAU+twist;
		float x = (UV.x-.5)*side;
		float reach = COLOR.r*.535;
		float f = .49+twist*.39;
		vec3 across = vec3(1.,.04,-.11*x);
		vec3 axis = normalize(vec3(1.3*x+.86*twist,-.08*side+.24*twist,-1.));
		vec3 curl = vec3(.32*twist,side*f,.285);
		vec3 dir = normalize(axis+2.*t*curl);
		vec3 binormal = normalize(cross(dir,across));
		vec3 radial = cos(angle)*cross(binormal,dir)+sin(angle)*binormal;
		float thickness = COLOR.g*.0135*(1.-t*.961);
		VERTEX += (t*axis+t*t*curl)*reach-.015*axis+thickness*radial;
		n = normalize(radial);
		v = dir;
		tangent = normalize(cross(n,v));
	}
	frame = mat3(tangent,v,n);
	NORMAL = n;
}

void fragment() {
	vec2 uv = UV;
	uv.x = mix(uv.x,1.-uv.x,step(0.,-side));
	uv.y = min(1.,uv.y*.85+.067*(1.-side));
	vec3 tissue = texture(hide,uv).rgb;
	vec2 step_uv = vec2(1./1536.,1./768.);
	float dx = texture(hide,uv+vec2(step_uv.x*side,0.)).b-tissue.b;
	float dy = texture(hide,uv+vec2(0.,step_uv.y)).b-tissue.b;
	float fine = 1.-smoothstep(.0012,.012,fwidth(uv.y));
	float angle = (uv.x-.5)*PI;
	float fold = UV.y+.021*(tissue.r-.5)+.006*sin(angle*14.+phase);
	float rim = 1.-smoothstep(.041,.096,fold);
	float line = 1.-smoothstep(.007,.027,abs(fold-.008));
	float crease = 1.-smoothstep(0.,.044,abs(fold-.118-.01*sin(angle*4.)));
	float recess = smoothstep(.37,.84,UV.y)+.4*smoothstep(1.11,1.56,abs(angle));
	float pressure = .23*effort+.43*tissue.g;
	vec3 bruise = vec3(.186,.084,.085);
	vec3 fat = vec3(.623,.414,.301);
	vec3 flesh = mix(bruise,fat,tissue.r);
	flesh *= .89+.29*tissue.b;
	flesh = mix(flesh,vec3(.317,.063,.071),pressure);
	flesh = mix(flesh,vec3(.549,.164,.133)*(.69+.54*tissue.b),rim);
	flesh = mix(flesh,vec3(.348,.044,.058),line);
	float occ = clamp(1.-.4*crease-.66*recess-.26*(1.-aperture)*line,.18,1.);
	float bump = (.74-.56*rim)*fine;
	vec3 normal = normalize(frame*vec3(-dx*bump,-dy*bump,1.));
	NORMAL = normalize(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*normal);
	if (!OUTPUT_IS_SRGB) {
		flesh = pow(flesh,vec3(2.2));
	}
	ALBEDO = flesh*occ;
	AO = occ;
	AO_LIGHT_AFFECT = .59;
	ROUGHNESS = mix(.54-.10*tissue.r+.086*crease,.177,rim);
	SPECULAR = mix(.34,.66,rim);
	CLEARCOAT = rim*.63;
	CLEARCOAT_ROUGHNESS = .132;
	BACKLIGHT = flesh*vec3(.33,.13,.09)*(.64+.36*rim);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	SSS_STRENGTH = .19+.11*rim;
#endif
	EMISSION = flesh*(.026+.066*line)*occ;
	if (COLOR.a<.5) {
		ALBEDO = vec3(.192,.117,.091)*(.5+COLOR.b)*(OUTPUT_IS_SRGB ? 1. : .14);
		NORMAL = normalize(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*frame[2]);
		ROUGHNESS = .38;
		SPECULAR = .27;
		CLEARCOAT = .11;
		EMISSION = ALBEDO*.029;
		BACKLIGHT = ALBEDO*.29;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		SSS_STRENGTH = 0.;
#endif
	}
}
