// galaxy.glsl — dense desert night sky flying toward you, with a Milky Way
// band and a slowly rotating spiral galaxy. Built like starfield.glsl:
//   * keeps the terminal's own alpha, so transparency/blur stay intact
//   * adds light only where the terminal is dark (BLEND_THRESH)
//   * parallax layers that zoom outward from the centre (FLY_SPEED)
// Shadertoy-compatible. Enable with: custom-shader = shaders/galaxy.glsl

// ---- tunables ---------------------------------------------------------------
#define LAYERS        3       // parallax star layers (near -> far)
#define DENSITY       0.45    // >1 = more stars, <1 = fewer
#define BRIGHTNESS    0.4     // overall star brightness
#define BLEND_THRESH  0.35    // only draw over terminal darker than this
#define FLY_SPEED     0.04    // forward motion; 0 = still sky
#define TWINKLE       0.35    // 0 = steady, 1 = strong twinkle
#define MILKY_WAY     0.4     // band strength; 0 = off
#define MW_ANGLE     -0.6     // band angle (radians)
#define GALAXY        0.3     // spiral galaxy brightness; 0 = off
#define GALAXY_CENTER vec2(0.66, 0.40)
#define ROT_SPEED     0.025
#define MAX_LIGHT     0.35    // hard cap on added light (keeps text readable)
// ----------------------------------------------------------------------------

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash12(i);
    float b = hash12(i + vec2(1.0, 0.0));
    float c = hash12(i + vec2(0.0, 1.0));
    float d = hash12(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    mat2 r = mat2(0.8, 0.6, -0.6, 0.8);
    for (int i = 0; i < 3; i++) {
        v += a * noise(p);
        p = r * p * 2.1;
        a *= 0.5;
    }
    return v;
}

// Star colour by temperature: mostly white, some blue, a few yellow/orange.
vec3 starTint(float h) {
    if (h < 0.15) return vec3(0.70, 0.80, 1.00);
    if (h < 0.80) return vec3(0.95, 0.96, 1.00);
    if (h < 0.93) return vec3(1.00, 0.92, 0.78);
    return vec3(1.00, 0.72, 0.55);
}

// One layer of stars on a jittered grid (3x3 neighbourhood so stars can sit
// on cell borders). Steep magnitude curve: many faint, few bright.
vec3 starLayer(vec2 uv, float scale, float prob, float maxSize, float glow, float seed) {
    vec2 g = uv * scale;
    vec2 id = floor(g);
    vec2 f = fract(g);
    vec3 acc = vec3(0.0);
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 o = vec2(float(x), float(y));
            vec2 cid = id + o + seed;
            float h = hash12(cid);
            if (h > prob) continue;
            vec2 rnd = hash22(cid + 17.3);
            vec2 pos = o + rnd - f;
            float d = length(pos) / scale;
            float m = pow(hash12(cid + 5.5), 3.0);
            float size = maxSize * (0.25 + 0.75 * m);
            float core = exp(-d * d / (size * size) * 2.0);
            float halo = exp(-d / (size * 3.0 + 1e-4)) * glow * m;
            float tw = 1.0 - TWINKLE * 0.5 * (1.0 + sin(iTime * (0.7 + 2.5 * rnd.x) + rnd.y * 50.0)) * (1.0 - m);
            acc += starTint(hash12(cid + 9.1)) * (core + halo) * (0.35 + 1.1 * m) * tw;
        }
    }
    return acc;
}

vec3 spiralGalaxy(vec2 uv) {
    if (dot(uv, uv) > 1.2) return vec3(0.0); // nothing visible out here
    float t = iTime * ROT_SPEED;
    vec2 p = uv;
    p.y *= 1.9;
    float cs = cos(0.55), sn = sin(0.55);
    p = mat2(cs, -sn, sn, cs) * p;

    float r = length(p);
    float ang = atan(p.y, p.x) - t;
    float spiral = sin(2.0 * ang - 3.0 * log(r + 0.001) * 1.6);
    float arm = pow(0.5 + 0.5 * spiral, 2.5);

    float dust  = fbm(p * 6.0 + vec2(t * 2.0, 0.0));
    float lanes = noise(p * 14.0 - vec2(0.0, t * 3.0));
    arm *= 0.55 + 0.9 * dust;
    arm *= 1.0 - 0.45 * smoothstep(0.35, 0.75, lanes);

    float falloff = exp(-r * 2.6);
    float core = exp(-r * r * 45.0);
    float halo = exp(-r * 6.0) * 0.35;

    vec3 armCol = mix(vec3(0.45, 0.55, 1.0), vec3(1.0, 0.55, 0.85), dust);
    vec3 col = armCol * arm * falloff * 1.3;
    col += vec3(1.0, 0.92, 0.78) * core * 1.6;
    col += vec3(0.55, 0.45, 0.95) * halo;
    return col;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    float aspect = iResolution.x / iResolution.y;
    vec2 centeredUV = (uv - 0.5) * vec2(aspect, 1.0);
    float t = iTime;

    // ---- Milky Way band (distant, so it does not fly): haze + dust rifts.
    float ca = cos(MW_ANGLE), sa = sin(MW_ANGLE);
    vec2 muv = mat2(ca, -sa, sa, ca) * centeredUV;
    float bandDist = abs(muv.y + 0.12 * sin(muv.x * 2.0 + 0.7));
    float band = exp(-bandDist * bandDist * 9.0) * MILKY_WAY;
    vec3 sky = vec3(0.0);
    if (band > 0.01) {
    float cloud = fbm(muv * vec2(3.0, 7.0) + vec2(t * 0.006, 0.0));
    float dark  = noise(muv * vec2(5.0, 12.0) + 31.0);
    float mwHaze = band * (0.35 + 0.9 * cloud) * (1.0 - 0.55 * smoothstep(0.45, 0.8, dark));

    sky = vec3(0.10, 0.11, 0.17) * mwHaze;
    sky += vec3(0.80, 0.82, 0.95) * mwHaze * 0.25 * noise(muv * 60.0); // unresolved glow
    }

    // ---- Stars: parallax layers flying outward from the centre.
    // Each layer cycles its zoom smoothly and fades at both ends of the cycle,
    // so there is no visible pop when it wraps.
    float edgeFade = 1.0 - smoothstep(0.35, 0.9, length(centeredUV));
    float extra = 1.0 + 2.5 * band; // denser inside the Milky Way
    vec3 stars = vec3(0.0);
    for (int i = 0; i < LAYERS; i++) {
        float fi = float(i);
        float depth = 0.4 + fi * 0.3;
        float phase = fract(t * FLY_SPEED * depth + fi / float(LAYERS));
        float zoom = exp2(phase);                       // 1 -> 2, continuous
        float fade = smoothstep(0.0, 0.2, phase) * (1.0 - smoothstep(0.8, 1.0, phase));
        if (FLY_SPEED == 0.0) { zoom = 1.0; fade = 1.0; }
        vec2 zuv = centeredUV / zoom;

        // Near layers: few, big, bright. Far layers: many, tiny, faint.
        float k = fi / float(LAYERS - 1);
        float scale   = mix(20.0, 320.0, k * k) ;
        float prob    = mix(0.12, 0.55, k) * DENSITY * (k > 0.4 ? extra : 1.0);
        float maxSize = mix(0.0040, 0.0005, k);
        float glow    = mix(1.0, 0.0, k);
        float weight  = mix(1.6, 0.35, k);

        stars += starLayer(zuv, scale, prob, maxSize, glow, fi * 37.0) * weight * fade;
    }
    stars *= edgeFade * BRIGHTNESS;

    // ---- Spiral galaxy (distant, drifts with the slowest layer).
    vec3 gal = spiralGalaxy((uv - GALAXY_CENTER) * vec2(aspect, 1.0)) * GALAXY;

    vec3 light = sky + stars + gal;
    light = light / (1.0 + light * 0.6); // tone map
    light = min(light, vec3(MAX_LIGHT));

    // ---- Composite like starfield.glsl: add light only over dark terminal,
    // keep the terminal's own alpha so transparency and blur stay intact.
    vec4 term = texture(iChannel0, uv);
    float luma = dot(term.rgb, vec3(0.299, 0.587, 0.114));
    float blend = smoothstep(BLEND_THRESH * 0.4, BLEND_THRESH, 1.0 - luma);
    vec3 col = term.rgb + light * blend;
    fragColor = vec4(col, term.a);
}
