// The old wallpaper frosts over, then the new one clears from the centre
// outwards behind a soft frosted front.
uniform float strength;   // = 0.035: blur radius at full frost, in screen heights
uniform float smoothness; // = 0.35: width of the frosted front

const int SAMPLES = 24;
const float GOLDEN_ANGLE = 2.39996323;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Golden-angle disc, rotated per pixel: the jitter reads as frost grain
// instead of the stepped copies a fixed sample grid leaves.
vec2 tap(int i, float rot, float radius) {
    float fi = float(i) + 0.5;
    float a = fi * GOLDEN_ANGLE + rot;
    return vec2(cos(a) / ratio, sin(a)) * sqrt(fi / float(SAMPLES)) * radius;
}

vec4 frostFrom(vec2 uv, float amount, float rot) {
    if (amount < 0.001) return getFromColor(uv);
    vec4 acc = vec4(0.0);
    for (int i = 0; i < SAMPLES; i++) acc += getFromColor(uv + tap(i, rot, amount * strength));
    return acc / float(SAMPLES);
}

vec4 frostTo(vec2 uv, float amount, float rot) {
    if (amount < 0.001) return getToColor(uv);
    vec4 acc = vec4(0.0);
    for (int i = 0; i < SAMPLES; i++) acc += getToColor(uv + tap(i, rot, amount * strength));
    return acc / float(SAMPLES);
}

vec4 transition(vec2 uv) {
    float rot = hash(uv) * 6.2831853;

    // 0 at the centre, 1 at the corners
    float d = length((uv - 0.5) * vec2(ratio, 1.0)) / length(vec2(ratio, 1.0) * 0.5);

    float w = smoothness;
    float front = mix(-w, 1.0 + w, smoothstep(0.25, 1.0, progress));
    float ahead = smoothstep(front - w, front + w, d); // 1 where the old one still shows

    float frostOld = smoothstep(0.0, 0.4, progress);
    float frostNew = ahead;

    vec4 c = mix(frostTo(uv, frostNew, rot), frostFrom(uv, frostOld, rot), ahead);
    float haze = mix(frostNew * (1.0 - ahead), frostOld, ahead);
    c.rgb = mix(c.rgb, vec3(1.0), 0.05 * haze);
    return c;
}
