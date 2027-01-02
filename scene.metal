#include <metal_stdlib>
using namespace metal;

float speed(ulong value) { return value > 100000 ? -float(value-100001) : float(value); }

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
                      array<texture2d<float>,16> masks [[texture(1)]],
                      texture2d<float, access::write> output [[texture(17)]],
                      constant ulong *args [[buffer(0)]], uint2 tid [[thread_position_in_grid]]) {
    uint2 origin(uint(args[82] & 0xfffffffful), uint(args[82] >> 32));
    uint2 full(uint(args[84] & 0xfffffffful), uint(args[84] >> 32));
    bool cropped = (full.x != 0 && full.y != 0);
    uint2 p = tid + origin;
    uint2 writePos = cropped ? tid : p;
    if (writePos.x >= output.get_width() || writePos.y >= output.get_height()) return;
    constexpr sampler linearFilter(coord::normalized, address::clamp_to_edge, filter::linear);
    float2 size = cropped ? float2(full) : float2(output.get_width(), output.get_height());
    float2 uv = (float2(p) + 0.5f) / size - 0.5f;
    ulong canvas = args[1]/4;
    float2 scale = size / (canvas ? float2(canvas%10000,canvas/10000%10000) : float2(image.get_width(), image.get_height()));
    if (args[1]%4 == 0) uv *= scale / max(scale.x,scale.y);
    if (args[1]%4 == 1) uv *= scale / min(scale.x,scale.y);
    uv += 0.5f;
    if (any(uv < 0) || any(uv > 1)) {
        output.write(float4(0,0,0,1),writePos);
        return;
    }
    if (canvas) {
        float t = float(args[0])*0.001f;
        float3 rgb = 0;
        for (int i=0; i<16; i++) {
            constant ulong *layer = args+2+5*i;
            if (!layer[0]) break;
            uint flags = uint(layer[0]-2000)/1024;
            float alpha = float((layer[0]-2000)%1024)*0.001f;
            float2 center = float2(layer[1],layer[2])*1e-6f-100.f;
            float2 q = (uv-center)/(float2(layer[3],layer[4])*1e-6f);
            if (flags&1) q.x += 0.003f*sin(2.f*t+q.y*6.f+i)*smoothstep(-0.5f,0.45f,-q.y);
            if (flags&10) {
                float angle = (flags&2) ? t*0.12f : sin(t+i)*0.023f*exp(-dot(q,q)*12.f);
                q = float2x2(cos(angle),sin(angle),-sin(angle),cos(angle))*q;
            }
            if (flags&4) alpha *= 0.8f+0.2f*cos(t*1.9f);
            if (flags&128) q.y += 0.002f*sin(q.y*192.f+2.f*t+smoke(uv*24.f+t*0.5f)*5.f);
            q += 0.5f;
            if (any(q<0) || any(q>1)) continue;
            float4 color = masks[i].sample(linearFilter,q);
            if (flags&16) {
                for (int k=0;k<4;k++) color += masks[i].sample(linearFilter,q+float2(cos(k*1.571f),sin(k*1.571f))*0.002f);
                color *= 0.2f;
            }
            if (flags&32) color.rgb += 0.13f*pow(saturate(sin(uv.x*12.f+uv.y*5.f+t)),8.f);
            if (flags&64) color.rgb += (grain(float2(p)+floor(t*24.f))-0.5f)*0.075f+0.018f*sin(uv.y*950.f-t);
            rgb = mix(rgb,color.rgb,color.a*alpha);
        }
        uint kind = uint(canvas/100000000);
        if (kind == 2) rgb += 0.1f*smoke(uv*6.f+float2(t*0.15f,0));
        else if (kind) {
            for (int s=0;s<2;s++) {
                float2 pos = uv*float2(23,14)*(1.f+s*0.65f)+float2(t*0.1f,t*(kind==1 ? -0.55f : 0.28f))*(s+1.f);
                float seed = grain(floor(pos));
                float d = length(fract(pos)-0.2f-0.6f*float2(seed,fract(seed*73.f)));
                rgb += exp(-d*d*600.f)*smoothstep(0.55f,1.f,seed)*(0.5f+0.35f*sin(seed*50.f+t*2.f));
            }
        }
        output.write(float4(rgb,1),writePos);
        return;
    }
    if (args[2] >= 100 || args[2] == 8) {
        float2 baseUV = uv;
        if (args[2] == 8) {
            float t = float(args[0])*0.001f;
            float amount = masks[0].sample(linearFilter,uv).r;
            float wave = sin(uv.y*180.f+t*2.4f+smoke(uv*24.f+t*0.5f)*5.f);
            baseUV += amount*float2(0.001f*cos(t+uv.x*48.f),0.003f*wave);
        }
        float3 rgb = image.sample(linearFilter,baseUV).rgb;
        for (int i = 0; i < 16; ++i) {
            constant ulong *plane = args + 2 + i*5;
            if (!plane[0]) break;
            if (plane[0] < 100) continue;
            float2 center = float2(plane[1],plane[2])*1e-6f - 100.f;
            float2 local = (uv-center)/(float2(plane[3],plane[4])*1e-6f) + 0.5f;
            if (any(local < 0) || any(local > 1)) continue;
            int end = i + 1;
            while (end < 16 && args[2+end*5] == 1) ++end;
            for (int j=end-1; j>i; --j) {
                constant ulong *motion = args + 2 + 5*j;
                float2 flow = (masks[j].sample(linearFilter,local).rg - 127.f/255.f)*2;
                float strength = float(motion[2])*0.001f;
                local += flow * (0.996f * strength * strength * sin(float(args[0])*speed(motion[1])*1e-6f));
            }
            float4 over = masks[i].sample(linearFilter,local);
            rgb = mix(rgb,over.rgb,over.a*float(plane[0]-100)*0.001f);
        }
        output.write(float4(rgb,1),writePos);
        return;
    }
    float3 flame = 0;
    float opacity = 0;
    float glitter = 0;
    float split = 0;
    float clouds = 0;
    int top = args[83] ? min(int(args[83]), 16) - 1 : 15;
    for (int i = top; i >= 0; --i) {
        constant ulong *settings = args + 2 + 5*i;
        if (!settings[0]) continue;
        float t = float(args[0]) * 0.001f * speed(settings[1]) * 0.001f;
        float strength = float(settings[2]) * 0.001f;
        if (settings[0] == 4) {
            float2 cell = uv * float2(image.get_width(),image.get_height()) / max(2.f,float(settings[3])*0.003f);
            float seed = grain(floor(cell));
            float2 d = abs(fract(cell)-0.5f);
            float star = exp(-32.f*min(d.x,d.y)-8.f*max(d.x,d.y));
            float pulse = pow(saturate(sin(t*9.f+seed*71.f)),6.f);
            glitter += strength*star*pulse*step(seed,float(settings[4])*0.001f)*5.f;
            continue;
        }
        if (settings[0] == 5) { split += strength; continue; }
        float2 mask = masks[i].sample(linearFilter,uv).rg;
        float2 flow = (mask - 127.f/255.f) * 2;
        if (settings[0] == 7) {
            float2 source = float2(settings[3],settings[4])*0.001f;
            float2 dir = float2(cos(strength),-sin(strength));
            float2 q = (uv-source)*28.f-dir*t;
            float n = smoke(q)+0.4f*smoke(q*2.2f+t*0.4f);
            uv += mask.r*0.008f*(dir*(n-0.6f)+float2(-dir.y,dir.x)*sin(n*6.f));
        } else if (settings[0] == 1) {
            uv += flow * (0.996f * strength * strength * sin(t));
        } else if (settings[0] == 2) {
            t += (float(settings[4])-1000.f)*0.001f;
            float k = floor(t);
            float jump = smoothstep(1.f-float(settings[3])*0.001f,1.f,0.5f-0.5f*cos(M_PI_F*fract(t)));
            float2 eye = mix(gaze(k),gaze(k+1),jump) + strength * float2(sin(t),cos(t));
            uv += mask.r * eye * 0.001f;
        } else if (settings[0] == 6) {
            float2 pos = uv * max(1.f,float(settings[3])*0.003f) + float2(t*0.12f,t*0.025f);
            clouds += mask.r*strength*smoothstep(0.32f,0.88f,smoke(pos)*0.7f+smoke(pos*3.f)*0.3f);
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
    if (split > 0) {
        float2 shift = (uv-0.5f)*length(uv-0.5f)*split*0.03f;
        rgb.r = image.sample(linearFilter,uv+shift).r;
        rgb.b = image.sample(linearFilter,uv-shift).b;
    }
    rgb = mix(rgb,flame,opacity);
    output.write(float4(mix(rgb,float3(1),saturate(clouds))+glitter,1),writePos);
}
