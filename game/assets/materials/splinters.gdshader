shader_type particles;
render_mode disable_velocity;

// One local tangent plane per event. No actor, damage or game RNG is read
// back from the particle buffer. CUSTOM is age, size, spin and life fraction.
uniform vec4 floor_plane = vec4(0.,1.,0.,0.);
uniform float aperture : hint_range(0.,2.) = .25;
uniform bool wood = false;

float between(inout uint state) {
	state ^= state << 13u;
	state ^= state >> 17u;
	state ^= state << 5u;
	return float(state & 65535u) / 65535.;
}

void start() {
	uint series = (NUMBER+1u)*747796405u ^ (RANDOM_SEED | 1u);
	float yaw = between(series)*6.2831853;
	float up = mix(.29,1.,between(series));
	vec3 radial = vec3(cos(yaw),0.,sin(yaw));
	vec3 flow = radial*sqrt(max(0.,1.-up*up))+vec3(0.,up,0.);
	VELOCITY = flow*mix(1.48,4.54,between(series));
	TRANSFORM = mat4(1.);
	vec3 offset = (radial*sqrt(between(series))+vec3(0.,between(series)*.24,0.))*aperture;
	TRANSFORM[3].xyz = offset;
	CUSTOM = vec4(0.,mix(.36,1.14,between(series)),between(series)*12.-6.,mix(.61,1.,between(series)));
	COLOR = vec4(vec3(.64+.36*between(series)),1.);
}

void process() {
	CUSTOM.x += DELTA;
	float progress = CUSTOM.x/(LIFETIME*CUSTOM.w);
	if (progress >= 1.) {
		ACTIVE = false;
	}
	vec3 p = TRANSFORM[3].xyz;
	VELOCITY *= exp(-(wood?.25:.63)*DELTA);
	VELOCITY.y -= 9.81*DELTA;
	p += VELOCITY*DELTA;
	float gap = dot(p,floor_plane.xyz)+floor_plane.w-.018;
	if (gap < 0.) {
		p -= floor_plane.xyz*gap;
		float hit = min(0.,dot(VELOCITY,floor_plane.xyz));
		VELOCITY = (VELOCITY-floor_plane.xyz*hit)*.63 - floor_plane.xyz*hit*(wood?.22:.37);
		CUSTOM.z *= .65;
	}
	vec3 y = normalize(VELOCITY+vec3(.0003,0.,0.));
	if (wood) {
		float turn = CUSTOM.z*CUSTOM.x*2.7;
		y = normalize(vec3(sin(turn),cos(turn),.42*sin(turn*.83)));
	}
	vec3 x = normalize(cross(y,abs(y.z)<.94?vec3(0.,0.,1.):vec3(1.,0.,0.)));
	vec3 z = cross(x,y);
	float size = CUSTOM.y*(1.-smoothstep(.41,1.,progress));
	TRANSFORM = mat4(vec4(x*size,0.),vec4(y*size,0.),vec4(z*size,0.),vec4(p,1.));
}
