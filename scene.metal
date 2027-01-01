#include <metal_stdlib>
using namespace metal;

float2 gaze(float t) {
    return sin(t * 1.9f) + sin(float2(1, 2) + t * 2.5f);
}

float grain(float2 uv) {
    float3 v = fract(uv.xyx * float3(0.113f, 0.127f, 0.097f));
    v += dot(v, v.yzx + 19.19f);
    return fract((v.x + v.y) * v.z);
}

float smoke(float2 uv) {
    float2 cell = floor(uv);
    float2 f = smoothstep(0.f, 1.f, fract(uv));
    float a = mix(grain(cell), grain(cell + float2(1,0)), f.x);
    float b = mix(grain(cell + float2(0,1)), grain(cell + 1), f.x);
    return mix(a, b, f.y);
}

kernel void wallpaper(texture2d<float> image [[texture(0)]],
                      array<texture2d<float>,8> masks [[texture(1)]],
                      texture2d<float, access::write> output [[texture(9)]],
                      constant ulong *args [[buffer(0)]], uint2 p [[thread_position_in_grid]]) {
    constexpr sampler linearFilter(coord::normalized, address::clamp_to_edge, filter::linear);
    float2 size(output.get_width(), output.get_height());
    float2 uv = (float2(p) + 0.5f) / size - 0.5f;
    float2 scale = size / float2(image.get_width(), image.get_height());
    if (args[1] == 0) uv *= scale / max(scale.x,scale.y);
    if (args[1] == 1) uv *= scale / min(scale.x,scale.y);
    uv += 0.5f;
    if (any(uv < 0) || any(uv > 1)) {
        output.write(float4(0,0,0,1),p);
        return;
    }
    if (args[2] >= 100) {
        float3 rgb = image.sample(linearFilter,uv).rgb;
        for (int i = 0; i < 8; ++i) {
            constant ulong *plane = args + 2 + i*5;
            if (!plane[0]) break;
            float2 center = float2(plane[1],plane[2])*1e-6f - 100.f;
            float2 local = (uv-center)/(float2(plane[3],plane[4])*1e-6f) + 0.5f;
            if (any(local < 0) || any(local > 1)) continue;
            float4 over = masks[i].sample(linearFilter,local);
            rgb = mix(rgb,over.rgb,over.a*float(plane[0]-100)*0.001f);
        }
        output.write(float4(rgb,1),p);
        return;
    }
    float3 flame = 0;
    float opacity = 0;
    for (int i = 7; i >= 0; --i) {
        constant ulong *settings = args + 2 + 5*i;
        if (!settings[0]) continue;
        float t = float(args[0]) * 0.001f * float(settings[1]) * 0.001f;
        float strength = float(settings[2]) * 0.001f;
        float2 mask = masks[i].sample(linearFilter,uv).rg;
        float2 flow = (mask - 127.f/255.f) * 2;
        if (settings[0] == 1) {
            uv += flow * (0.996f * strength * strength * sin(t));
        } else if (settings[0] == 2) {
            t += (float(settings[4])-1000.f)*0.001f;
            float k = floor(t);
            float jump = smoothstep(1.f-float(settings[3])*0.001f,1.f,0.5f-0.5f*cos(M_PI_F*fract(t)));
            float2 eye = mix(gaze(k),gaze(k+1),jump) + strength * float2(sin(t),cos(t));
            uv += mask.r * eye * 0.001f;
        } else {
            float energy = min(dot(flow,flow),1.f);
            if (energy > 0.0001f) {
                float2 q = uv * float2(42,24) * float(settings[3]) * 0.001f + float2(0,t*2);
                float n = smoke(q - flow * 2) * 0.7f + smoke(2.3f*q) * 0.3f;
                float heat = 1.f-abs(2.f*n-1.f);
                opacity = saturate(strength * smoothstep(0.f,0.5f,energy*heat));
                flame = float3(1,0.8f-0.55f*heat,0);
            }
        }
    }
    float3 rgb = image.sample(linearFilter,uv).rgb;
    output.write(float4(mix(rgb,flame,opacity),1),p);
}
