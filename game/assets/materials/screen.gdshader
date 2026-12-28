shader_type canvas_item;
uniform float danger : hint_range(0.0,1.0) = 0.0;
uniform float strength : hint_range(0.0,1.0) = 0.6;
uniform float outage : hint_range(0.0,1.0) = 0.0;
uniform float blink : hint_range(0.0,1.0) = 0.0;
void fragment() {
    vec2 uv = UV * 2.0 - 1.0;
    float vignette = smoothstep(0.25, 1.5, length(uv));
    vec3 tint = mix(vec3(0.01, 0.025, 0.032), vec3(0.22, 0.025, 0.018), danger);
    COLOR = vec4(tint, vignette * (0.38 + danger * 0.36) * strength);
    if (outage > 0.0) {
        float darkness = outage * (.31 + .23 * vignette);
        COLOR = vec4(mix(COLOR.rgb, vec3(.007,.009,.012),outage),max(COLOR.a,darkness));
    }
    if (blink > 0.0) {
        float opening = (1.0 - blink) * (1.4 - 0.35 * uv.x * uv.x);
        float lid = smoothstep(opening - 0.03, opening + 0.03, abs(uv.y));
        COLOR = mix(COLOR, vec4(0.012, 0.022, 0.028, 1.0), lid);
    }
}

