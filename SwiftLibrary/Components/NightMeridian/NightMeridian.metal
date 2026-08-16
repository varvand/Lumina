#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Self-contained and prefixed: every .metal file in the target links into one
// default library, so helpers must not share names with the other components.
//
// A night sky held far out of focus, reduced to atmosphere: the galactic band
// as one smooth sweep of light over deep blue, and nothing else. Nothing here is
// textured — the only high-frequency content in the frame is the grain, which is
// what keeps it in step with the rest of the library rather than turning into an
// astronomy picture.

float nightHash(float2 p) {
    float3 q = fract(float3(p.x, p.y, p.x) * float3(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float2 nightRotate(float2 p, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return float2(c * p.x - s * p.y, s * p.x + c * p.y);
}

[[ stitchable ]] half4 nightMeridian(
    float2 position,
    half4 sourceColor,
    float2 size,
    float time,
    float drift,
    float bloom,
    float grain,
    float2 touchPosition,
    float2 touchVelocity,
    float touchStrength
) {
    float2 uv = position / max(size, float2(1.0));
    float2 p = uv;

    float phase = time;

    // The sky wheels, slowly, the way it actually does.
    p.x += sin(p.y * 2.1 + phase * 0.27) * 0.021 * drift;
    p.y += cos(p.x * 1.8 - phase * 0.21) * 0.017 * drift;

    // The finger pulls the sky with it. Scaled by the offset itself so the
    // displacement falls to zero at the centre rather than pinching there.
    float2 touchUV = touchPosition / max(size, float2(1.0));
    float2 touchDelta = p - touchUV;
    float touchDistanceSquared = dot(touchDelta, touchDelta);
    float touchFalloff = exp(-touchDistanceSquared / 0.042) * touchStrength;
    float2 normalizedVelocity = touchVelocity / max(min(size.x, size.y), 1.0);
    normalizedVelocity = clamp(normalizedVelocity, float2(-0.045), float2(0.045));
    p -= touchDelta * touchFalloff * 0.62;
    p -= normalizedVelocity * touchFalloff * 2.6;

    const float3 periwinkle = float3(0.545, 0.588, 0.949); // #8B96F2
    const float3 pearl = float3(0.827, 0.867, 0.976);      // #D3DDF9
    const float3 gold = float3(0.980, 0.796, 0.502);       // #FACB80

    float3 light = float3(0.0);

    float wheel1 = sin(phase * 0.21);
    float wheel2 = cos(phase * 0.17 + 1.2);

    // The galactic band: one broad, smooth sweep, sampled per channel across its
    // width so its soft edges carry the library's chromatic split.
    {
        float2 band = nightRotate(p - float2(0.500 + wheel1 * 0.038, 0.520 + wheel2 * 0.034), -0.60);
        float across = band.y;
        float along = band.x;

        float width = 0.150;
        float split = 0.030 * drift;
        float3 sweep = float3(
            exp(-(across - split) * (across - split) / (width * width)),
            exp(-across * across / (width * width)),
            exp(-(across + split) * (across + split) / (width * width))
        );

        float3 tint = mix(periwinkle, gold, smoothstep(-0.42, 0.34, along));
        light += sweep * tint * 0.86;

        // A brighter spine, so the band has a centre to it.
        float3 spine = float3(
            exp(-(across - split) * (across - split) / (width * width * 0.16)),
            exp(-across * across / (width * width * 0.16)),
            exp(-(across + split) * (across + split) / (width * width * 0.16))
        );
        light += spine * mix(pearl, tint, 0.45) * 0.40;
    }

    // A press lifts the air it passes through.
    light *= 1.0 + touchFalloff * 0.50;

    // Filmic rolloff, so the brightest part of the sweep runs to pearl rather
    // than clipping to flat white.
    float3 color = 1.0 - exp(-light * bloom);

    // A trace of deep blue so the sky is night rather than absence.
    color += float3(0.013, 0.016, 0.036) * (1.0 - color);
    color = mix(float3(dot(color, float3(0.299, 0.587, 0.114))), color, 1.16);

    float grainCell = max(size.x, 1.0) / 640.0;
    float noise = nightHash(floor(position / grainCell) + floor(time * 24.0) * 71.0) - 0.5;
    color += noise * grain;

    float2 vignetteDelta = uv - 0.5;
    color *= 1.0 - 0.38 * dot(vignetteDelta, vignetteDelta);
    color = clamp(color, 0.0, 1.0);

    return half4(half3(color), 1.0h);
}
