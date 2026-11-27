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


vec3 bh_blackbody(float temperature) {
    const mat2x4 splineX = mat2x4(-0.2661293e9, -0.2343589e6, 0.8776956e3, 0.179910,
                                  -3.0258469e9,  2.1070479e6, 0.2226347e3, 0.240390);
    const mat3x4 splineY = mat3x4(-1.1063814, -1.34811020, 2.18555832, -0.20219683,
                                  -0.9549476, -1.37418593, 2.09137015, -0.16748867,
                                   3.0817580, -5.87338670, 3.75112997, -0.37001483);
    float rt = 1.0 / temperature;
    float rt2 = rt * rt;
    vec4 coeffX = vec4(rt2 * rt, rt2, rt, 1.0);
    float x = dot(coeffX, temperature < 4000.0 ? splineX[0] : splineX[1]);
    float x2 = x * x;
    vec4 coeffY = vec4(x2 * x, x2, x, 1.0);
    float z = 1.0 / dot(coeffY, temperature < 2222.0 ? splineY[0] : temperature < 4000.0 ? splineY[1] : splineY[2]);
    vec3 xyz = vec3(x * z, 1.0, z);
    xyz.z -= xyz.x + 1.0;
    const mat3 xyzToSrgb = mat3( 3.24097, -0.96924,  0.05563,
                                -1.53738,  1.87597, -0.20398,
                                -0.49861,  0.04156,  1.05697);
    return max(xyzToSrgb * xyz, vec3(0.0));
}

float bh_pcurve(float x) {
    float x2 = x * x;
    return 12.207 * x2 * x2 * (1.0 - x);
}

mat3 bh_rotateMatrix(float x, float y, float z) {
    mat3 matx = mat3(1.0, 0.0, 0.0,
                     0.0, cos(x), sin(x),
                     0.0, -sin(x), cos(x));
    mat3 maty = mat3(cos(y), 0.0, -sin(y),
                     0.0, 1.0, 0.0,
                     sin(y), 0.0, cos(y));
    mat3 matz = mat3(cos(z), sin(z), 0.0,
                     -sin(z), cos(z), 0.0,
                     0.0, 0.0, 1.0);
    return maty * matx * matz;
}

void bh_warpSpace(inout vec3 eyevec, inout vec3 raypos) {
    vec3 origin = vec3(0.0);
    float singularityDist = distance(raypos, origin);
    float warpFactor = 1.0 / (singularityDist * singularityDist + 0.000001);
    vec3 singularityVector = normalize(origin - raypos);
    float warpAmount = 0.06;
    eyevec = normalize(eyevec + singularityVector * warpFactor * warpAmount);
}

float bh_hash13(vec3 p) {
    p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
    p *= 17.0;
    return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float bh_noise3(vec3 position) {
    vec3 p = floor(position);
    vec3 f = fract(position);
    f = f * f * (3.0 - 2.0 * f);
    float n000 = bh_hash13(p);
    float n100 = bh_hash13(p + vec3(1.0, 0.0, 0.0));
    float n010 = bh_hash13(p + vec3(0.0, 1.0, 0.0));
    float n110 = bh_hash13(p + vec3(1.0, 1.0, 0.0));
    float n001 = bh_hash13(p + vec3(0.0, 0.0, 1.0));
    float n101 = bh_hash13(p + vec3(1.0, 0.0, 1.0));
    float n011 = bh_hash13(p + vec3(0.0, 1.0, 1.0));
    float n111 = bh_hash13(p + vec3(1.0, 1.0, 1.0));
    return mix(
        mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
        mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
        f.z
    );
}

float bh_cloudFBM(vec3 position, vec3 shift) {
    const int octaves = 4;
    const float octAlpha = 0.87;
    const float octScale = 2.5;
    const float octShift = (octAlpha / octScale) / float(octaves);
    float accum = 0.0;
    float alpha = 0.5;
    for (int i = 0; i < octaves; i++) {
        accum += alpha * bh_noise3(position);
        position = (position + shift) * octScale;
        alpha *= octAlpha;
    }
    return accum + octShift;
}

float bh_ign(vec2 c) {
    return fract(52.9829189 * fract(0.06711056 * c.x + 0.00583715 * c.y));
}

vec3 bh_stars(vec3 worldDir, vec3 sunDir, float t) {
    float angleY = t * 0.001;
    mat3 rotY = mat3(cos(angleY), 0.0, sin(angleY),
                     0.0, 1.0, 0.0,
                     -sin(angleY), 0.0, cos(angleY));
    worldDir = rotY * worldDir;

    const float scale = 384.0;
    const float coverage = 0.007;
    // iterationT runs at 0.04 because the pipeline tonemaps + lifts darks afterwards
    // (LinearToCurve in Final.glsl). We have no tonemap, so a 0.04 star reads as
    // ~10/255 sRGB and gets swallowed by the bloom-lifted background. Scale up to
    // keep the star/sky contrast roughly matched. Coverage stays 1:1 with the
    // original so the star *distribution* is unchanged.
    const float maxLuminance = 0.28;
    const float minTemperature = 4000.0;
    const float maxTemperature = 8000.0;

    // Rodrigues-rotate worldDir so sunDir maps onto +Z (same as original)
    float cosine = dot(sunDir, vec3(0.0, 0.0, 1.0));
    vec3 axis = cross(sunDir, vec3(0.0, 0.0, 1.0));
    float cosecantSquared = 1.0 / max(dot(axis, axis), 1e-6);
    worldDir = cosine * worldDir + cross(axis, worldDir)
             + (cosecantSquared - cosecantSquared * cosine) * dot(axis, worldDir) * axis;

    vec3 p = worldDir * scale;
    ivec3 i = ivec3(floor(p));
    vec3 f = p - vec3(i);
    float r = dot(f - 0.5, f - 0.5);

    vec3 i3 = fract(vec3(i) * vec3(443.897, 441.423, 437.195));
    i3 += dot(i3, i3.yzx + 19.19);
    vec2 hash = fract((i3.xx + i3.yz) * i3.zy);
    hash.y = 2.0 * hash.y - 4.0 * hash.y * hash.y + 3.0 * hash.y * hash.y * hash.y;

    // remapSaturate(hash.x, 1.0 - coverage, 1.0)
    float c = clamp((hash.x - (1.0 - coverage)) / coverage, 0.0, 1.0);
    // remapSaturate(r, 0.25, 0.0)
    float rTerm = clamp((r - 0.25) / -0.25, 0.0, 1.0);
    return (maxLuminance * rTerm * c * c) * bh_blackbody(mix(minTemperature, maxTemperature, hash.y));
}

void bh_accretion(inout vec3 color, vec3 rayDir, vec3 lightDir, float t) {
    const float steps = 50.0;
    const float rSteps = 1.0 / steps;
    const float stepLength = 0.2;

    const float discRadius = 2.25;
    const float discWidth  = 3.5;
    const float discInner  = discRadius - discWidth * 0.5;
    // const float discOuter = discRadius + discWidth * 0.5; // unused, kept for parity

    float noise = bh_ign(gl_FragCoord.xy);

    vec3 eye    = -lightDir * 8.0;
    vec3 rayPos = eye + rayDir * 3.0;

    mat3 rotation = bh_rotateMatrix(0.1, 0.0, -0.35);

    vec3 result = vec3(0.0);
    float transmittance = 1.0;

    rayPos += rayDir * stepLength * noise;

    for (int i = 0; i < 50; i++) {
        if (transmittance < 0.0001) break;

        bh_warpSpace(rayDir, rayPos);
        rayPos += rayDir * stepLength;

        vec3 discPos = rotation * rayPos;

        float r = length(discPos);
        // atan2(-discPos.zx) == atan2(vec2(-discPos.z, -discPos.x))
        // The custom atan2(v) computes atan2(v.y, v.x), so map to atan(y, x).
        float p = atan(-discPos.x, -discPos.z);
        float h = discPos.y;

        float radialGradient = 1.0 - clamp((r - discInner) / discWidth * 0.5, 0.0, 1.0);
        float dist = abs(h);

        float discThickness = 0.1 * radialGradient;

        float fr = abs(r - discInner) + 0.4;
        fr = fr * fr;
        float fade = fr * fr * 0.04;
        float bloomFactor = 1.0 / (h * h * 40.0 + fade + 0.00002);
        bloomFactor *= clamp(2.0 - abs(dist) / discThickness, 0.0, 1.0);
        bloomFactor = bloomFactor * bloomFactor;

        float dr = bh_pcurve(radialGradient);
        float density = dr;

        density *= clamp(1.0 - abs(dist) / discThickness, 0.0, 1.0);
        density = clamp(density * 0.7, 0.0, 1.0);
        density = clamp(density + bloomFactor * 0.1, 0.0, 1.0);

        if (density > 0.0001) {
            // ACCRETIONDISC_DETAIL_ALONG_LONGTITUDE is disabled in iterationT defaults
            vec3 discCoord = vec3(r, 0.0, h * 0.1) * 3.5;
            float fbm = bh_cloudFBM(discCoord, t * vec3(0.03, 0.05, 0.0));
            fbm = fbm * fbm;
            fbm = fbm * fbm;

            density *= fbm * dr;

            float gr = 1.0 - radialGradient;
            gr = gr * gr;
            float glowStrength = 1.0 / (gr * gr * 400.0 + 0.002);
            vec3 glow = bh_blackbody(2700.0 + glowStrength * 50.0) * glowStrength;

            // ACCRETIONDISC_DOPPLER_EFFECT enabled by default in iterationT
            glow *= sin(p - 1.07) * 0.75 + 1.0;

            float stepTransmittance = exp2(-density * 7.0);
            float integral = 1.0 - stepTransmittance;
            transmittance *= stepTransmittance;

            result += integral * transmittance * glow;
        }

        // Hot inner torus rim (Blackbody 12000K) — independent of disc density
        vec2 tor = vec2(1.0, 0.01);
        float torusDist = length(length(discPos + vec3(0.0, -0.05, 0.0)) - tor);
        float bloomDisc = 1.0 / (pow(torusDist, 3.5) + 0.001);
        vec3 torCol = bh_blackbody(12000.0);
        bloomDisc *= step(0.5, r);

        result += torCol * bloomDisc * 0.1 * transmittance;
    }
    result *= rSteps;

    // STAR_TYPE > 0 — stars layered behind the lensed scene
    color += bh_stars(rayDir, lightDir, t);
    color *= transmittance;
    color += result;
}

vec3 blackHole(vec3 d, float t) {
    // Match iterationT End-sky animation: timeFactor matches END_PLANET_CYCLE = 15.0
    const float TAU = 6.28318530718;
    const float END_PLANET_CYCLE = 15.0;
    float timeFactor = fract(t * ((1.0 / 60.0) / END_PLANET_CYCLE) + 0.282) * TAU;

    // Substitute for worldShadowVector (slowly orbiting sun direction).
    // The +Y bias gives the BH a stable up/down framing while the camera
    // sweeps around it (eye = -lightDir * 8.0 inside bh_accretion).
    vec3 lightDir = normalize(vec3(sin(timeFactor), 0.2, cos(timeFactor)));

    vec3 col = vec3(0.0);
    bh_accretion(col, d, lightDir, t);
    return col;
}

void main() {
    vec3 d = worldDir();
    float t = uTime * uSpeed;
    vec3 col = blackHole(d, t);
    col *= smoothstep(-0.35, -0.05, d.y);
    fragColor = vec4(col, uAlpha);
}
