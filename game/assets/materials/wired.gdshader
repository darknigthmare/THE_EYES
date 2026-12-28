shader_type spatial;
// Opaque wired safety glass. The local coordinates are in metres. Diffusion
// increases with the distance between each part of the figure and the pane.
uniform sampler2D dirt : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float mark = 0.0;
uniform float phase = 0.0;
uniform float presence = 0.0;
uniform float aperture = 0.0;
varying vec2 pane;

void vertex() {
	pane = VERTEX.xy;
}

float limb(vec2 p, vec2 a, vec2 b, float bottom, float top) {
	vec2 path = b-a;
	float u = clamp(dot(p-a,path)/dot(path,path),0.,1.);
	return length(p-a-path*u)-mix(bottom,top,u);
}

float hand(vec2 p, float contact) {
	// Wrist, thenar eminence, knuckles and five spread fingers.
	float d = limb(p, vec2(-.024,-.065),vec2(.0,.015),.036,.055);
	d = min(d, limb(p, vec2(.003,-.014),vec2(-.051,.004),.043,.022));
	d = min(d, limb(p, vec2(-.051,.004),vec2(-.097,.047),.021,.013));
	d = min(d, limb(p, vec2(-.036,.037),vec2(-.066,.136),.018,.012));
	d = min(d, limb(p, vec2(-.007,.043),vec2(-.015,.164),.019,.011));
	d = min(d, limb(p, vec2(.018,.038),vec2(.044,.144),.017,.011));
	d = min(d, limb(p, vec2(.04,.023),vec2(.082,.104),.016,.01));
	float penumbra = mix(.088,.012,contact);
	return 1.-smoothstep(-penumbra,penumbra,d);
}

float behind(vec2 p, vec2 view, float grit) {
	float reach = smoothstep(.03,.37,phase)*(1.-smoothstep(.64,.99,phase));
	float press = smoothstep(.12,.43,phase)*(1.-smoothstep(.58,.75,phase));
	vec2 glass = p+vec2(.008*grit,0.);
	vec2 point = glass-vec2(.312+.098*(1.-press),.049-.42*(1.-reach)-.127*smoothstep(.57,.74,phase));
	point += view*(.119-.117*press);
	float print = hand(point,press);
	vec2 wrist = point+vec2(.024,.06);
	float forearm = limb(wrist,vec2(.014,-.01),vec2(.078,-.515),.042,.092);
	float arm = 1.-smoothstep(-.072,.083,forearm);
	vec2 q = glass+view*(.30-.21*reach);
	q.y += .31*(1.-reach);
	q.x += .093*(1.-reach);
	vec2 face = q-vec2(-.072,-.342-.045*sin(phase*4.2));
	face = mat2(vec2(.963,-.27),vec2(.27,.963))*face;
	float skull = length(face*vec2(1.,.84))-.169;
	skull = min(skull,limb(face,vec2(0.,-.068),vec2(.013,-.179),.136,.081));
	float d = limb(q,vec2(.0,-.753),vec2(-.044,-.488),.138,.085);
	d = min(d,limb(q,vec2(-.21,-.725),vec2(.21,-.783),.15,.152));
	d = min(d,limb(q,vec2(.196,-.781),vec2(.396,-.485),.121,.097));
	float shade = 1.-smoothstep(-.14,.11,d);
	float blur = .071+.16*(1.-reach);
	float head = 1.-smoothstep(-blur,blur,skull+.014*grit);
	return max(max(arm*.78,print),max(head,.88*shade))*reach;
}

void fragment() {
	vec2 uv = pane*vec2(.88,.61)+vec2(.236,.519)*mark;
	vec3 mist = texture(dirt,uv).rgb;
	vec3 drops = texture(dirt,uv*vec2(3.83,.56)).rgb;
	float scale = clamp((1.-mist.r)*2.+.62*(1.-mist.b)+.6*(1.-drops.b),0.,1.);
	vec2 strands = vec2(pane.x+pane.y,pane.x-pane.y)*13.2;
	vec2 wires = abs(fract(strands)-.5);
	vec2 aa = max(fwidth(strands),vec2(.0001));
	vec2 mesh = (1.-smoothstep(vec2(.014),vec2(.014)+aa,wires))*.014/(.014+aa);
	float grid = 1.-.7*max(mesh.x,mesh.y);
	float bay = floor(pane.x/1.24+.5);
	vec2 local = vec2(pane.x-1.24*bay,pane.y);
	float border = min(.586-abs(local.x),.907-abs(local.y));
	float spill = .34+.66*smoothstep(0.,.26,border-.048*scale);
	float glow = .41+.59*fract(sin((mark+.178)*1.579+bay*2.965)*126.3);
	float shade = 0.;
	if (presence>.001 && abs(pane.x-aperture)<.86) {
		vec3 eye = (INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz;
		vec3 offset = eye*mat3(MODEL_MATRIX);
		vec2 view = clamp(offset.xy/max(.35,offset.z),vec2(-1.5),vec2(1.5));
		shade = behind(pane-vec2(aperture,0.),view,mist.b-.5)*presence;
	}
	vec3 tint = mix(vec3(.286,.345,.317),vec3(.474,.542,.461),glow);
	if (!OUTPUT_IS_SRGB) {
		tint = pow(tint,vec3(2.2));
	}
	float veil = (1.-shade*.96)*grid*spill;
	ALBEDO = tint*(.14+.52*veil)*(.64+.36*mist.r);
	EMISSION = tint*veil*(.48-.18*scale)*(.8+.2*drops.b);
	ROUGHNESS = .25+.25*scale;
	METALLIC = .05;
	SPECULAR = .54;
	NORMAL_MAP = texture(relief,uv).rgb;
	NORMAL_MAP_DEPTH = .05+.043*scale;
}
