#version 150

uniform float uTime;
uniform vec2 uResolution;
uniform vec3 uColor;
uniform float uAlpha;
uniform float uSpeed;
uniform float uScale;
uniform float uIntensity;
uniform vec3 uCamRight;
uniform vec3 uCamUp;
uniform vec3 uCamForward;
uniform float uFov;
uniform float FogStart;
uniform float FogEnd;
uniform vec4 FogColor;
uniform int FogShape;

in vec2 vScreen;
out vec4 fragColor;

vec3 worldDir() {
    float t = tan(radians(uFov) * 0.5);
    float aspect = uResolution.x / uResolution.y;

    return normalize(uCamRight * (vScreen.x * aspect * t)
                   + uCamUp * (vScreen.y * t)
                   + uCamForward);
}

vec3 rgb2hsv(vec3 c) {
    vec4 K = vec4(0.0, -1.0/3.0, 2.0/3.0, -1.0);
    vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
    vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
    float d = q.x - min(q.w, q.y);

    return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1.0e-10)),
                d / (q.x + 1.0e-10),
                q.x);
}

vec3 hsv2rgb(vec3 c) {
    vec3 rgb = clamp(abs(mod(c.x * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
    return c.z * mix(vec3(1.0), rgb, c.y);
}

const mat3 ROT = mat3(
     0.36, -0.8,  0.48,
     0.48,  0.6,  0.64,
    -0.8,   0.0,  0.6
);

vec3 gHsv;

vec3 palette(vec3 q, float k, float t, float fi) {
    float h = gHsv.x
            + 0.10 * sin(q.y * 0.9 * k + fi + t)
            + 0.07 * sin(q.z * 0.8 * k - fi * 0.7 - t * 0.8);

    float s = clamp(gHsv.y + 0.12, 0.45, 0.9);

    return hsv2rgb(vec3(fract(h), s, 1.0));
}

void main() {
    vec3 dir = worldDir();

    // Default neon violet-blue.
    vec3 baseColor = dot(uColor, uColor) < 0.000001
                   ? vec3(0.56, 0.50, 0.96)
                   : uColor;

    gHsv = rgb2hsv(baseColor);

    vec3 q = dir * uScale;
    float t = uTime * uSpeed * 0.4;

    vec3 glow = vec3(0.0);

    for (int n = 1; n <= 8; n++) {
        float fi = float(n);

        q += 0.5 * sin(q.yzx * 1.2 + t * (0.5 + 0.11 * fi) + fi * 2.1);
        q = ROT * q;

        float phi = q.x + q.y * 0.6 + fi * 1.3 + t * 0.4;
        float d = abs(sin(phi));

        // Narrow bright core + wide soft halo.
        float core = 0.018 / (d + 0.018);
        float halo = 0.055 / (d + 0.12);

        glow += palette(q, 1.0, t, fi) * (core + halo * 0.32);
    }

    glow /= 8.0;

    vec3 base = palette(q, 0.55, t, 0.0);
    vec3 col = base * 0.24 + glow * 3.0;

    col = 1.0 - exp(-col * (0.5 + uIntensity * 40.0) * 1.5);

    float skyDist = mix(FogEnd, FogStart, clamp(dir.y, 0.0, 1.0));
    float fogValue = skyDist <= FogStart ? 0.0
                   : (skyDist < FogEnd ? smoothstep(FogStart, FogEnd, skyDist) : 1.0);

    col = mix(col, FogColor.rgb, fogValue * FogColor.a);

    fragColor = vec4(col, uAlpha);
}
