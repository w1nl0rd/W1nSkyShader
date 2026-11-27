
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

vec3 lava(vec3 d, float t) {
    vec3 p = d * 1.5 * max(uScale, 0.001) + vec3(t * 0.12, 0.0, t * 0.05);
    float v = fbm3(p) * 0.6 + fbm3(p * 2.3 + t * 0.2) * 0.4;

    vec3 c1 = vec3(0.6, 0.05, 0.0);
    vec3 c2 = vec3(1.0, 0.4, 0.0);
    vec3 c3 = vec3(1.0, 0.9, 0.3);

    if (dot(uColor, uColor) > 0.000001) {
        vec3 base = normalize(max(uColor, vec3(0.0001)));
        c1 *= base / vec3(1.0, 0.4, 0.3);
        c2 *= base / vec3(1.0, 0.4, 0.3);
        c3 *= base / vec3(1.0, 0.4, 0.3);
    }

    vec3 col = vec3(0.0);
    col += c1 * smoothstep(-0.5, 0.4, v);
    col += c2 * smoothstep(-0.1, 0.7, v);
    col += c3 * smoothstep(0.4, 1.0, v);
    return col;
}

void main() {
    vec3 d = worldDir();
    float t = uTime * uSpeed;
    vec3 col = lava(d, t);
    col *= smoothstep(-0.15, 0.05, d.y);
    col *= max(uIntensity, 0.0) * 100.0;
    fragColor = vec4(col, uAlpha);
}
