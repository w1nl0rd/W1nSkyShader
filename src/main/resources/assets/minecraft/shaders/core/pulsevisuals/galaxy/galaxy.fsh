
#version 150

in vec2 vScreen;
out vec4 fragColor;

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

vec3 worldDir() {
    float t = tan(radians(uFov) * 0.5);
    float aspect = uResolution.x / uResolution.y;
    return normalize(uCamRight * (vScreen.x * aspect * t)
                   + uCamUp * (vScreen.y * t)
                   + uCamForward);
}

float n3(vec3 p) {
    return sin(p.x * 3.0 + sin(p.y * 2.7 + p.z * 1.3))
         * cos(p.y * 1.1 + cos(p.x * 2.3 + p.z * 0.7));
}

float fbm3(vec3 p) {
    float v = 0.0;
    float a = 1.0;
    for (int i = 0; i < 6; i++) {
        v += n3(p) * a;
        p *= 2.0;
        a *= 0.5;
    }
    return v;
}

vec3 rgb2hsv(vec3 c) {
    vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
    vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
    vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
    float d = q.x - min(q.w, q.y);
    return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)),
                d / (q.x + 1e-10), q.x);
}

vec3 hsv2rgb(vec3 c) {
    vec3 rgb = clamp(abs(mod(c.x * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
    return c.z * mix(vec3(1.0), rgb, c.y);
}

vec3 galaxy(vec3 d, float t) {
    float scale = max(uScale, 0.001) / 5.0;
    vec2 p = d.xz * 1.5 * scale;
    float r = length(p);
    float a = atan(p.y, p.x) + r * 3.0 + t * 0.1;
    float arms = 0.5 + 0.5 * sin(a * 3.0);
    float core = exp(-r * 2.5);
    float dust = fbm3(d * 4.0 * scale + t * 0.05);

    vec3 col = vec3(0.0);
    col += vec3(0.15, 0.1, 0.35) * arms * exp(-r * 1.5);
    col += vec3(1.0, 0.9, 0.7) * core;
    col += vec3(0.3, 0.5, 1.0) * dust * arms * 0.4;

    col *= max(scale, 1.0);

    if (dot(uColor, uColor) > 0.000001) {
        vec3 base = normalize(uColor);
        vec3 baseHsv = rgb2hsv(base);
        vec3 colorHsv = rgb2hsv(max(col, vec3(0.0001)));

        float hueOffset = fract(colorHsv.x - 0.58);
        float hue = fract(baseHsv.x + hueOffset * 0.35);
        col = hsv2rgb(vec3(hue, baseHsv.y, colorHsv.z));
    }

    return col;
}

void main() {
    vec3 d = worldDir();
    float t = uTime * uSpeed;

    vec3 col = galaxy(d, t);
    col *= smoothstep(-0.15, 0.05, d.y);
    col *= max(uIntensity, 0.0) * 100.0;

    fragColor = vec4(col, uAlpha);
}
