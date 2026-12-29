#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

constant float GOLD = 1.6180340;

static float3 facing(int i) {
    float a = i & 1 ? -1 : 1, b = i & 2 ? -1 : 1, c = i & 4 ? -1 : 1;
    if (i < 8) { return float3(a, b, c) / sqrt(3.0); }
    int k = (i - 8) / 4;
    int m = (i - 8) % 4;
    a = m & 1 ? -1 : 1;
    b = m & 2 ? -1 : 1;
    float3 v = float3(0, a / GOLD, b * GOLD) / sqrt(3.0);
    return k == 0 ? v : k == 1 ? v.yzx : v.zxy;
}

static float3 upward(float3 n) {
    float best = -2;
    float3 top = float3(0);
    for (int i = 0; i < 12; i++) {
        float a = i & 1 ? -1 : 1, b = i & 2 ? -1 : 1;
        float3 v = float3(0, a * GOLD, b) / sqrt(1 + GOLD * GOLD);
        int k = i / 4;
        v = k == 0 ? v : k == 1 ? v.yzx : v.zxy;
        float d = dot(v, n) + dot(v, float3(0.013, 0.021, 0.008));
        if (d > best) { best = d; top = v; }
    }
    return normalize(top - n * dot(top, n));
}

static float3 spun(float3 v, float3 axis, float angle) {
    return v * cos(angle) + cross(axis, v) * sin(angle) + axis * dot(axis, v) * (1 - cos(angle));
}

static float hash(float3 p) { return fract(sin(dot(p, float3(12.99, 78.23, 37.72))) * 43758.5453); }

static float cloud(float3 p) {
    float3 i = floor(p), f = fract(p);
    f = f * f * (3 - 2 * f);
    float a = mix(mix(hash(i), hash(i + float3(1, 0, 0)), f.x), mix(hash(i + float3(0, 1, 0)), hash(i + float3(1, 1, 0)), f.x), f.y);
    float b = mix(mix(hash(i + float3(0, 0, 1)), hash(i + float3(1, 0, 1)), f.x), mix(hash(i + float3(0, 1, 1)), hash(i + float3(1, 1, 1)), f.x), f.y);
    return mix(a, b, f.z);
}

[[ stitchable ]] half4 die(float2 p, SwiftUI::Layer words, float2 size, float reach, float lean, float roll, half4 deep, half4 bright, texture2d<half> digits) {
    constexpr sampler s(address::clamp_to_zero, filter::linear);
    const float inner = 0.7946545;
    float3 table = normalize(float3(0, sin(lean), cos(lean)));
    float3 flat_ = normalize(float3(0, cos(lean), -sin(lean)));
    float3 front = facing(0), rise = upward(front), side = cross(rise, front);
    float3 axis = normalize(float3(0.86, -0.42, 0.30));
    float3 sun = normalize(float3(-0.45, 0.62, 0.64));
    float2 mid = size / 2;
    float3 glowing = float3(bright.rgb);
    half4 sum = half4(0);
    for (int sy = 0; sy < 2; sy++) for (int sx = 0; sx < 2; sx++) {
        float2 q = (p + (float2(sx, sy) - 0.5) * 0.5 / 1.5 - mid) / reach;
        float3 o = float3(q.x, -q.y, 3), dir = float3(0, 0, -1);
        o = spun(o, axis, -roll);
        dir = spun(dir, axis, -roll);
        float3x3 world = float3x3(float3(1, 0, 0), flat_, table);
        float3x3 body = float3x3(side, rise, front);
        o = body * (transpose(world) * o);
        dir = body * (transpose(world) * dir);
        float enter = -1e4, leave = 1e4;
        int face = -1;
        for (int i = 0; i < 20; i++) {
            float3 n = facing(i);
            float along = dot(n, dir), gap = inner - dot(n, o);
            float t = gap / along;
            if (along < 0) { if (t > enter) { enter = t; face = i; } } else if (along > 0) { leave = min(leave, t); }
        }
        if (enter >= leave || face < 0) { continue; }
        float3 hit = o + dir * enter, n = facing(face);
        float next = -2;
        float3 beside = n;
        for (int i = 0; i < 20; i++) {
            if (i == face) { continue; }
            float d = dot(facing(i), hit);
            if (d > next) { next = d; beside = facing(i); }
        }
        float edge = smoothstep(0.055, 0.0, inner - next);
        float3 soft = normalize(n + beside * edge * 0.95);
        float3 up = upward(n), right = cross(up, n);
        float3 seen = spun(world * (transpose(body) * soft), axis, roll);
        float3 plain = spun(world * (transpose(body) * n), axis, roll);
        float2 at = float2(dot(hit, right), dot(hit, up));
        float ink;
        if (face == 0) {
            ink = words.sample(mid + float2(at.x, -at.y) * reach).a;
        } else {
            float2 cell = float2(at.x, -at.y) / 0.86 + 0.5;
            int slot = (face * 7) % 20;
            ink = all(cell > 0) && all(cell < 1) ? digits.sample(s, (cell + float2(slot % 5, slot / 5)) / float2(5, 4)).a * 0.26 : 0;
        }
        float3 within = hit + refract(dir, n, 0.68) * 0.45;
        float swirl = cloud(within * 2.3 + cloud(within * 4.1) * 1.7);
        swirl = smoothstep(0.28, 0.78, swirl);
        swirl *= face == 0 ? 0.7 : 1.0;
        float light = 0.42 + 0.72 * max(dot(plain, sun), 0.0);
        float3 color = mix(float3(deep.rgb), glowing, swirl * 0.75 + 0.12) * light;
        float3 bounce = reflect(float3(0, 0, -1), plain);
        float window = smoothstep(0.72, 0.99, dot(bounce, normalize(float3(-0.35, 0.75, 0.55))));
        color += window * 0.20 + pow(1 - max(plain.z, 0.0), 3.0) * glowing * 0.5;
        color += edge * (0.10 + 0.75 * pow(max(dot(seen, sun), 0.0), 3.0)) * mix(glowing, float3(1), 0.55);
        color = mix(color, float3(1.0, 0.97, 0.90) * (0.45 + 0.62 * max(dot(plain, sun), 0.0) + 0.05), ink);
        sum += half4(half3(clamp(color, 0.0, 1.0)), 1);
    }
    half4 o = sum / 4;
    float2 g = (p - mid) / reach - float2(0.10, 0.50);
    float shade = 0.52 * smoothstep(1.28, 0.55, length(g / float2(1.0, 0.78)));
    return half4(o.rgb, o.a + half(shade) * (1 - o.a));
}
