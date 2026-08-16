#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

float spectralHash(float2 p) {
    float3 q = fract(float3(p.x, p.y, p.x) * float3(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

/// Cross-section of a veil: a wide gaussian haze wrapped around a tighter
/// filament. The two scales together read as a lit sheet seen edge-on rather
/// than a flat painted stripe.
float spectralProfile(float distance, float thickness) {
    float t = distance / max(thickness, 0.0001);
    float haze = exp(-t * t);
    float filament = exp(-t * t * 11.0);
    return haze * 0.68 + filament * 0.52;
}

/// Height of a veil's centreline at `x`, from a tilt plus two folding harmonics.
float spectralCenter(float x, float baseY, float tilt, float2 amp, float2 freq, float2 phase) {
    float y = baseY + tilt * (x - 0.5);
    y += amp.x * sin(x * freq.x + phase.x);
    y += amp.y * sin(x * freq.y + phase.y);
    return y;
}

/// Slope of that centreline — how steeply the sheet is folding at `x`.
float spectralSlope(float x, float tilt, float2 amp, float2 freq, float2 phase) {
    return tilt
        + amp.x * freq.x * cos(x * freq.x + phase.x)
        + amp.y * freq.y * cos(x * freq.y + phase.y);
}

/// Samples the veil once per channel, offset across its thickness. The offset
/// grows with the fold's steepness, so the sheet splits into spectral fringes
/// exactly where it turns away from the viewer — the same way a prism does.
float3 spectralBand(float2 p, float centerY, float slope, float thickness, float dispersion) {
    float distance = p.y - centerY;
    float split = dispersion * (thickness / 0.09) * (0.30 + 0.70 * min(abs(slope), 2.2));
    return float3(
        spectralProfile(distance - split, thickness),
        spectralProfile(distance, thickness),
        spectralProfile(distance + split, thickness)
    );
}

[[ stitchable ]] half4 spectralFold(
    float2 position,
    half4 sourceColor,
    float2 size,
    float time,
    float fold,
    float bloom,
    float grain,
    float2 touchPosition,
    float2 touchVelocity,
    float touchStrength
) {
    float2 uv = position / max(size, float2(1.0));
    float2 p = uv;

    // Everything folds on this clock. Each veil then reads it at its own rate so
    // the sheets never lock into a repeating pattern with one another.
    float phase = time;

    // A slow swell across the whole field, so the stack breathes as a group.
    p.y += sin(p.x * 2.4 + phase * 0.31) * 0.012 * fold;
    p.x += cos(p.y * 1.9 - phase * 0.24) * 0.009 * fold;

    // The finger acts as a lens: it pushes the sheets radially aside and drags
    // them along with the swipe. The radial push is scaled by `touchDelta`
    // itself rather than by a normalized direction — a normalized direction
    // reverses across the touch point, which pinches these thin sheets into a
    // visible vortex. Scaling by the offset makes the displacement fall to zero
    // at the centre, so the lens stays smooth all the way through.
    float2 touchUV = touchPosition / max(size, float2(1.0));
    float2 touchDelta = p - touchUV;
    float touchDistanceSquared = dot(touchDelta, touchDelta);
    float touchFalloff = exp(-touchDistanceSquared / 0.042) * touchStrength;
    float2 normalizedVelocity = touchVelocity / max(min(size.x, size.y), 1.0);
    normalizedVelocity = clamp(normalizedVelocity, float2(-0.045), float2(0.045));
    // Kept below 1.0: at 1.0 the centre of the lens would invert and fold.
    p -= touchDelta * touchFalloff * 0.72;
    p -= normalizedVelocity * touchFalloff * 3.1;

    const float3 magenta = float3(0.941, 0.345, 0.784);
    const float3 amber = float3(1.000, 0.604, 0.235);
    const float3 cyan = float3(0.333, 0.847, 0.941);
    const float3 violet = float3(0.541, 0.420, 0.961);
    const float3 gold = float3(1.000, 0.761, 0.290);
    const float3 rose = float3(1.000, 0.431, 0.612);
    const float3 indigo = float3(0.478, 0.361, 0.941);
    const float3 azure = float3(0.278, 0.478, 0.949);

    float dispersion = 0.042 * fold;
    float3 light = float3(0.0);

    // Veil 1 — the widest sheet, drifting across the upper third.
    {
        float2 amp = float2(0.098, 0.038) * fold;
        float2 freq = float2(2.6, 5.9);
        float2 ph = float2(phase * 0.37, phase * 0.53 + 2.1);
        float centerY = spectralCenter(p.x, 0.265, 0.160, amp, freq, ph);
        float slope = spectralSlope(p.x, 0.160, amp, freq, ph);
        float thickness = 0.054 * (1.0 + 0.30 * sin(p.x * 3.1 + phase * 0.29));
        float3 tint = mix(magenta, amber, smoothstep(-0.15, 1.05, p.x));
        float along = 0.74 + 0.26 * sin(p.x * 2.2 - phase * 0.21);
        light += spectralBand(p, centerY, slope, thickness, dispersion) * tint * (1.70 * along);
    }

    // Veil 2 — thin and steeply tilted, cutting across the other two.
    {
        float2 amp = float2(0.074, 0.031) * fold;
        float2 freq = float2(3.7, 7.3);
        float2 ph = float2(-phase * 0.44 + 1.3, phase * 0.61);
        float centerY = spectralCenter(p.x, 0.505, -0.265, amp, freq, ph);
        float slope = spectralSlope(p.x, -0.265, amp, freq, ph);
        float thickness = 0.033 * (1.0 + 0.42 * sin(p.x * 4.3 - phase * 0.33 + 1.1));
        float3 tint = mix(cyan, violet, smoothstep(-0.05, 0.95, p.x));
        float along = 0.70 + 0.30 * sin(p.x * 3.1 + phase * 0.27 + 0.8);
        light += spectralBand(p, centerY, slope, thickness, dispersion * 1.5) * tint * (2.05 * along);
    }

    // Veil 3 — the warm sheet through the lower half.
    {
        float2 amp = float2(0.086, 0.034) * fold;
        float2 freq = float2(3.1, 6.4);
        float2 ph = float2(phase * 0.29 + 4.2, -phase * 0.47 + 0.6);
        float centerY = spectralCenter(p.x, 0.755, 0.030, amp, freq, ph);
        float slope = spectralSlope(p.x, 0.030, amp, freq, ph);
        float thickness = 0.047 * (1.0 + 0.34 * sin(p.x * 2.7 + phase * 0.35 + 2.4));
        float3 tint = mix(gold, rose, smoothstep(-0.1, 1.0, p.x));
        float along = 0.72 + 0.28 * sin(p.x * 2.6 - phase * 0.24 + 2.2);
        light += spectralBand(p, centerY, slope, thickness, dispersion) * tint * (1.60 * along);
    }

    // Veil 4 — a broad, dim sheet behind the others that keeps the ink alive.
    {
        float2 amp = float2(0.105, 0.040) * fold;
        float2 freq = float2(1.9, 4.4);
        float2 ph = float2(-phase * 0.19 + 2.8, phase * 0.34 + 5.1);
        float centerY = spectralCenter(p.x, 0.560, -0.055, amp, freq, ph);
        float slope = spectralSlope(p.x, -0.055, amp, freq, ph);
        float thickness = 0.215 * (1.0 + 0.22 * sin(p.x * 1.7 - phase * 0.21));
        float3 tint = mix(indigo, azure, smoothstep(-0.2, 1.1, p.x));
        light += spectralBand(p, centerY, slope, thickness, dispersion * 0.6) * tint * 0.30;
    }

    // Where the sheets cross, the finger has pushed light into a denser pile;
    // lift that slightly so a press reads as a brightening, not just a shove.
    light *= 1.0 + touchFalloff * 0.45;

    // Filmic rolloff. Overlaps run into pastel instead of clipping to flat white,
    // which is what keeps the crossings looking like light rather than paint.
    float3 result = 1.0 - exp(-light * bloom);

    // A trace of ink so the darkest corners are not pure black.
    result += float3(0.010, 0.009, 0.019) * (1.0 - result);
    result = mix(float3(dot(result, float3(0.299, 0.587, 0.114))), result, 1.14);

    // Grain on a cell sized as a fraction of the frame, so the texture reads the
    // same in a thumbnail as it does full screen.
    float grainCell = max(size.x, 1.0) / 640.0;
    float noise = spectralHash(floor(position / grainCell) + floor(time * 24.0) * 29.0) - 0.5;
    result += noise * grain;

    // Gentle corner falloff, strongest at the very edges of the frame.
    float2 vignetteDelta = uv - 0.5;
    result *= 1.0 - 0.30 * dot(vignetteDelta, vignetteDelta);
    result = clamp(result, 0.0, 1.0);

    return half4(half3(result), 1.0h);
}
