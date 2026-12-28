shader_type spatial;
render_mode specular_schlick_ggx;

// Silvered glass, with an inscription and the fault suspended at different
// depths. No copied framebuffer. The stamp stays visible in the player's grip.
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D etched : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float mark = 0.0;
uniform bool cradled = false;
varying vec3 sphere;

void vertex() {
	sphere = normalize(VERTEX);
}

float mark_count(vec2 p, float number, float aa) {
	float x = abs(p.x);
	if (number>.5) {
		x = abs(x-(number>1.5 ? .112 : .056));
	}
	if (number>1.5) {
		x = min(x,abs(p.x));
	}
	float stroke = 1.-smoothstep(.017,.017+aa,x);
	float serif = (1.-smoothstep(.045,.045+aa,x))*smoothstep(.099,.106,abs(p.y));
	return max(stroke,serif)*(1.-smoothstep(.128,.128+aa,abs(p.y)));
}

float lamp(vec2 p, vec2 half_width) {
	vec2 gap = abs(p)-half_width;
	return 1.-smoothstep(.0,.032,max(gap.x,gap.y));
}


void fragment() {
	vec3 local = normalize(sphere);
	vec2 uv = UV*vec2(2.,1.)+vec2(.13*mark,.0);
	vec3 incident = normalize(vec3(dot(VIEW,TANGENT),dot(VIEW,BINORMAL),dot(VIEW,NORMAL)));
	float rim = pow(1.-clamp(incident.z,0.,1.),2.);
	vec3 scar = texture(etched,uv*1.6).rgb*2.-1.;
	float cracks = texture(patina,uv).r;
	vec2 drift = incident.xy*.079+.009*scar.xy;
	float cloud = texture(patina,uv+drift).g;
	float depth = texture(patina,uv*.5+drift*1.66).r;
	float curl = texture(patina,uv*vec2(1.,.72)-drift*.46+vec2(0.,mark)).b;
	float milk = smoothstep(.184,.832,.848*cloud+.54*depth+.18*curl);
	float vein = (1.-smoothstep(.0,.032,abs(depth-.326+.067*scar.x)))*smoothstep(.14,.41,cloud);
	float line = local.y-.076*sin(4.*TAU*UV.x+mark)-.063*sin(6.*TAU*UV.x);
	float aa = clamp(fwidth(line),.006,.075);
	float band = 1.-smoothstep(.032,.032+aa,abs(line));
	float piping = 1.-smoothstep(.006,.006+aa,abs(abs(line)-.071));
	float studs = (1.-smoothstep(.08,.38,abs(sin(UV.x*64.*PI))))*(1.-smoothstep(.007,.018+aa,abs(line)));
	float head = cradled ? .576 : .389;
	vec2 seal = vec2(local.x,(local.y-head)*(cradled ? 1.31 : 1.13));
	float radius = length(seal);
	float ring = 1.-smoothstep(.008,.009+aa,abs(radius-.231));
	float mount = 1.-smoothstep(.196,.196+aa,radius);
	float stroke = mark_count(seal,mark,aa)*smoothstep(.43,.64,abs(local.z));
	vec3 oxide = mix(vec3(.166,.098,.061),vec3(.69,.464,.237),clamp(.19+cracks+.16*scar.g,0.,1.));
	vec3 bronze = oxide*(.76+.18*studs-.41*mount)+vec3(.033,.087,.054)*scar.r;
	bronze = mix(bronze,vec3(.954,.801,.531),stroke);
	float coverage = max(max(band,piping),max(ring,mount));
	vec3 shell = mix(vec3(.032,.071,.068),vec3(.27,.347,.279),milk);
	vec3 fog = vec3(.34,.657,.603)*(.073+milk*.36+.138*rim);
	fog += vec3(.22,.34,.296)*(.28*vein+.18*curl);
	fog *= .71+.29*smoothstep(-.83,.56,local.y);
	vec3 reflect_ray = reflect(-VIEW,NORMAL);
	vec2 sky = reflect_ray.xy-vec2(-.312,.48)*reflect_ray.z;
	sky.y += .18*sky.x+.53*sky.x*sky.x;
	float glint = lamp(sky,vec2(.138,.204))*smoothstep(.024,.043,abs(sky.x+.025));
	glint *= .51+.49*smoothstep(.04,.087,abs(sky.y-.029));
	glint += lamp(reflect_ray.xy-vec2(.476,.14),vec2(.03,.231))*.51;
	glint *= smoothstep(.13,.57,reflect_ray.z);
	float gloss = .76*glint+.094*rim;
	if (!OUTPUT_IS_SRGB) {
		shell = pow(shell,vec3(2.2));
		bronze = pow(max(bronze,vec3(.0)),vec3(2.2));
		fog = pow(fog,vec3(1.63));
	}
	ALBEDO = mix(shell,bronze,coverage);
	SPECULAR = .54;
	METALLIC = coverage*.68;
	ROUGHNESS = .116+.075*cracks+.24*coverage;
	CLEARCOAT = .816*(1.-coverage);
	CLEARCOAT_ROUGHNESS = .097;
	NORMAL_MAP = texture(etched,uv).rgb;
	NORMAL_MAP_DEPTH = .081+.26*coverage;
	vec3 lift = bronze*((cradled ? .69 : .39)+.41*stroke);
	EMISSION = mix(fog+vec3(.747,.788,.709)*gloss,lift,coverage);
}
