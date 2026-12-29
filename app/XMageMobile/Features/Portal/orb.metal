#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

static float2 wrap(float2 d, float tilt, float2 half_, float2 reach, float grow) {
    float z = sqrt(max(1 - dot(d, d), 0.0));
    float3 n = float3(d.x, d.y, z);
    float c = cos(tilt), s = sin(tilt);
    float3 q = float3(n.x, n.y * c + n.z * s, n.z * c - n.y * s);
    float lat = asin(clamp(q.y, -1.0, 1.0)) - tilt, lon = atan2(q.x, q.z);
    return half_ + float2(lon * cos(lat), lat) * reach / grow;
}

[[ stitchable ]] half4 etched(float2 p, SwiftUI::Layer words, float2 size, float2 mid, float2 reach, float tilt, float grow, float level, float phase, float swell, float hue, float quiet, float flash, float sand, texture2d<half> orb) {
    constexpr sampler s(address::clamp_to_zero, filter::linear);
    float2 d = (p - mid) / reach;
    float l = length(d);
    float surface = mid.y + reach.y * (1 - 2 * level) + sin(p.x / reach.x * 3.4 + phase) * reach.y * (0.018 + swell) + sin(p.x / reach.x * 6.1 - phase * 1.7) * reach.y * swell * 0.5;
    surface = mix(surface, mid.y + reach.y * (1 - 2 * level) + reach.y * 0.16 * (1 - min(abs(d.x) * 1.6, 1.0)) - reach.y * 0.05, sand);
    float wet = level >= 1 ? 1 : level <= 0 ? 0 : smoothstep(-0.7, 0.7, p.y - surface);
    float ink = 0; float2 slope = 0;
    if (l < 0.985) {
        float2 e = float2(max(reach.x * 0.022, 0.7), 0);
        #define T(q) float(words.sample(wrap((q - mid) / reach, tilt, size / 2, reach, grow)).a)
        ink = T(p);
        float a = T(p + e.xy), b = T(p - e.xy), c = T(p + e.yx), f = T(p - e.yx);
        slope = float2(a - b, c - f);
        ink = ink * 0.8 + (a + b + c + f) * 0.05;
    }
    float2 bent = p - slope * reach * 0.16 - d * ink * reach * 0.10;
    half4 back = orb.sample(s, bent / size);
    if (hue > 0) { half g = dot(back.rgb, half3(0.25, 0.45, 0.30)); half3 warm = half3(1.75h, 0.78h, 0.16h) * (g * 1.35h) + half3(0.10h, 0.02h, 0) * back.a; back.rgb = mix(back.rgb, min(warm, back.a), half(hue)); }
    if (quiet > 0) { half g = dot(back.rgb, half3(0.3, 0.5, 0.2)); back.rgb = mix(back.rgb, half3(g) * half3(0.62h, 0.72h, 0.86h), half(quiet) * 0.75h); }
    back.rgb += half(flash) * back.a;
    float rim = level < 1 && level > 0 ? exp(-abs(p.y - surface) / (reach.y * 0.035)) * step(l, 0.97) * (1 - sand) : 0;
    half4 o = back * half(wet);
    if (sand > 0) {
        half g = dot(orb.sample(s, bent / size).rgb, half3(0.3, 0.5, 0.2));
        float grain = fract(sin(dot(floor(p * 2.2), float2(12.9898, 78.233))) * 43758.5453);
        half3 gold = half3(1.0h, 0.74h, 0.36h) * half(0.62 + 0.30 * sqrt(max(1 - l * l, 0.0)) - 0.22 * d.y + (grain - 0.5) * 0.16) + g * 0.12h;
        half3 smoke = half3(g) * half3(0.50h, 0.58h, 0.72h);
        half4 glassy = half4(mix(smoke, gold, half(wet)) * back.a, back.a);
        o = mix(o, glassy, half(sand));
    }
    o.rgb += half3(1.0h, 0.45h, 0.35h) * half(rim * 0.45) * o.a;
    float lit = dot(slope, normalize(float2(-0.55, -0.83)));
    half cut = half(ink), glow = half(clamp(lit, 0.0, 1.0)), dark = half(clamp(-lit, 0.0, 1.0)) * (0.35h + 0.65h * cut);
    half fade = half(1 - quiet * 0.35);
    half3 frost = mix(half3(0.93h, 0.95h, 1.0h), min(back.rgb * 1.7h + 0.50h, 1.0h), half(wet) * 0.62h);
    half fill = cut * mix(0.50h, 0.74h, half(wet)) * fade;
    o = half4(mix(o.rgb, frost, fill), max(o.a, fill));
    half shade = dark * 0.80h * fade;
    o = half4(o.rgb * (1 - shade), max(o.a, shade * 0.8h));
    half shineEdge = glow * 0.80h * fade;
    o = half4(mix(o.rgb, half3(1), shineEdge), max(o.a, shineEdge));
    return o;
}

[[ stitchable ]] half4 banded(float2 p, SwiftUI::Layer words, float2 size, float2 mid, float2 reach) {
    const float tilt = -0.46, centre = -0.36, tall = 0.47;
    float2 d = (p - mid) / (reach * 1.045);
    float l = length(d);
    if (l > 1.06) { return half4(0); }
    float z = sqrt(max(1 - l * l, 0.0));
    float c = cos(tilt), s = sin(tilt);
    float3 q = float3(d.x, d.y * c + z * s, z * c - d.y * s);
    float lat = asin(clamp(q.y, -1.0, 1.0)) - centre, lon = atan2(q.x, q.z);
    float soft = 1.0 / reach.y;
    float inside = 1 - smoothstep(1 - soft * 1.4, 1.0, l);
    float band = (1 - smoothstep(tall - soft, tall + soft, abs(lat))) * inside;
    float below = clamp(1 - (abs(lat) - tall) / 0.16, 0.0, 1.0) * inside * (lat > 0 ? 0.55 : 0.25);
    half4 o = half4(0, 0, 0, half(below));
    if (band <= 0) { return o; }
    float2 at = size / 2 + float2(lon * cos(centre), lat) * reach;
    half ink = words.sample(at).a;
    float line = smoothstep(0.022, 0.012, abs(abs(lat) - tall + 0.075));
    float light = 0.34 + 0.70 * pow(z, 0.75) - 0.10 * d.x - 0.05 * lat;
    light += 0.16 * exp(-pow((d.x + 0.42) / 0.16, 2.0));
    half3 paper = mix(half3(0.97h, 0.93h, 0.85h), half3(0.62h, 0.07h, 0.07h), half(line));
    paper = mix(paper, half3(0.15h, 0.02h, 0.03h), ink) * half(clamp(light, 0.0, 1.08));
    return half4(mix(o.rgb, paper, half(band)), max(o.a, half(band)));
}
