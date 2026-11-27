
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

vec3 nebula(vec3 d, float t) {
    float scale = max(uScale, 0.001) / 5.0;
    vec3 p = d * 2.0 * scale;
    vec3 n = vec3(fbm3(p + t * 0.3 + 1.0));

    vec3 c =
          vec3(0.1, 0.2, 0.6) / (length(p + vec3(sin(t * 2.2), 0.0, sin(t)) + n) * 2.1)
        + vec3(0.7, 0.5, 0.2) / (length(p + vec3(cos(t * 2.0), 0.0, sin(t)) + n) * 2.1)
        + vec3(1.3) / (length(p + vec3(sin(t * 1.2), 0.0, cos(t * 1.3)) + fbm3(p + t * 0.3 + 2.0)) * 2.1);

    c *= max(scale, 1.0);
    c = c * 0.8 / (3.5 + c);

    if (dot(uColor, uColor) > 0.000001) {
        vec3 base = normalize(uColor);
        vec3 baseHsv = rgb2hsv(base);
        vec3 colorHsv = rgb2hsv(max(c, vec3(0.0001)));

        float hueOffset = fract(colorHsv.x - 0.58);
        float hue = fract(baseHsv.x + hueOffset * 0.35);
        c = hsv2rgb(vec3(hue, baseHsv.y, colorHsv.z));
    }

    return c;
}

void main() {
    vec3 d = worldDir();
    float t = uTime * uSpeed;

    vec3 col = nebula(d, t);
    col *= smoothstep(-0.15, 0.05, d.y);
    col *= max(uIntensity, 0.0) * 100.0;

    fragColor = vec4(col, uAlpha);
}
