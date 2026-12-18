#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    vec2 grid;
    vec4 base;
    vec4 accent;
    vec4 hot;
    vec4 cool;
    vec4 dust;
    vec4 fur;
};

const float PI = 3.14159265;
const float LOOP = 40.0;
const float CYCLE = 0.88;
const float STEPS = 26.0;
const float REACH = 0.33;

const vec3 EYES = vec3(0.232, 0.066, 0.104);

const int FUR = 1, DARK = 2, PALE = 3, HOOF = 4, EYE = 5, CLOTH = 6, PINK = 7, TOOTH = 8, SAND = 9, CACTUS = 10;

float travel, gait, moving, jaw, blink, bob, swish;
vec3 earTurn[2];
mat3 neckM, headM;
vec3 neckA, neckB;
vec3 hip[4], knee[4], foot[4];
float tip[4];

float hash1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float bayer(vec2 p) {
    ivec2 c = ivec2(p) & 7;
    int x = c.x ^ c.y, y = c.y, v = 0;
    for (int b = 0; b < 3; b++) v = (v << 2) | (((x >> b) & 1) << 1) | ((y >> b) & 1);
    return (float(v) + 0.5) / 64.0;
}

float smin(float a, float b, float k) {
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}
float ellipsoid(vec3 p, vec3 r) {
    float a = length(p / r), b = length(p / (r * r));
    return a * (a - 1.0) / b;
}
float bone(vec3 p, vec3 a, vec3 b, float ra, float rb) {
    vec3 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - mix(ra, rb, h);
}
float box(vec3 p, vec3 b) {
    vec3 q = abs(p) - b;
    return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0);
}

mat3 aim(float yaw, float pitch, float roll) {
    vec3 f = vec3(cos(pitch) * cos(yaw), sin(pitch), cos(pitch) * sin(yaw));
    vec3 s = normalize(vec3(-sin(yaw), 0.0, cos(yaw)));
    vec3 u = cross(s, f);
    return mat3(f, u * cos(roll) + s * sin(roll), s * cos(roll) - u * sin(roll));
}

float window(float t, float a, float b, float e) {
    return smoothstep(a, a + e, t) * (1.0 - smoothstep(b - e, b, t));
}
float ease(float x) { x = clamp(x, 0.0, 1.0); return x * x * x - 0.5 * x * x * x * x; }

void pose(vec3 eye, float t, float kind) {
    float walk = 25.0, ramp = 1.6;
    float gone = ramp * ease(t / ramp) + max(t - ramp, 0.0);
    float late = clamp((t - walk) / ramp, 0.0, 1.0);
    gone = t < walk ? gone : walk - 0.5 * ramp + ramp * (late - ease(late));
    travel = (floor(time / LOOP) + gone / walk) * STEPS * CYCLE;
    moving = smoothstep(0.0, ramp, t) * (1.0 - smoothstep(walk, walk + ramp, t));
    gait = fract(travel / CYCLE);
    bob = moving * 0.018 * sin(gait * 4.0 * PI);

    for (int i = 0; i < 4; i++) {
        bool front = i >= 2;
        float side = (i & 1) == 0 ? 1.0 : -1.0;
        float order = i == 0 ? 0.0 : i == 2 ? 0.25 : i == 1 ? 0.5 : 0.75;
        float f = fract(gait - order);
        float swing = clamp(f / 0.25, 0.0, 1.0);
        bool up = f < 0.25;
        float x = up ? mix(-REACH, REACH, swing * swing * (3.0 - 2.0 * swing)) : mix(REACH, -REACH, (f - 0.25) / 0.75);
        float y = up ? sin(swing * PI) * 0.17 : 0.0;
        hip[i] = vec3(front ? 0.50 : -0.60, 1.13 + bob, side * (front ? 0.15 : 0.17));
        foot[i] = vec3((front ? 0.50 : -0.68) + x, 0.12 + y, side * 0.145);
        tip[i] = up ? sin(swing * PI) * (front ? -0.9 : -0.7) : 0.0;
        vec3 d = foot[i] - hip[i];
        float L = min(length(d), 1.078), A = 0.53, B = 0.55;
        float c = (A * A - B * B + L * L) / (2.0 * L);
        float h = sqrt(max(A * A - c * c, 0.0));
        vec3 n = normalize(d);
        vec3 w = normalize(cross(n, vec3(0.0, 0.0, 1.0)));
        knee[i] = hip[i] + n * c + w * h * (front ? -1.0 : 1.0);
    }

    float bray = kind < 0.5 ? window(t, 32.0, 37.0, 0.5) : 0.0;
    float graze = kind > 0.5 ? window(t, 27.5, 38.0, 1.6) : 0.0;
    float look = kind < 0.5 ? window(t, 27.0, 39.0, 1.2) : window(t, 12.0, 17.0, 1.0);
    float heave = sin((t - 32.0) * 7.5);

    neckA = vec3(0.56, 1.36 + bob, 0.0);
    float toward = atan(eye.z, eye.x - 1.0);
    float yaw = clamp(toward, -1.35, 1.35) * look + (1.0 - look) * 0.10 * sin(time * 0.7) * (1.0 - graze);
    yaw -= 0.75 * bray + 0.34 * look * (1.0 - bray) * sin(t * 0.55);
    float lift = 0.82 + 0.05 * moving * sin(gait * 4.0 * PI + 0.8);
    lift = mix(lift, -0.98 + 0.03 * sin(t * 3.0), graze);
    lift = mix(lift, 0.72 + 0.10 * heave, bray);
    neckM = aim(yaw * 0.38, lift, 0.0);
    neckB = neckA + neckM[0] * 0.74;
    float nod = -0.72 + 0.06 * moving * sin(gait * 4.0 * PI + 0.2);
    nod = mix(nod, -0.34, look);
    nod = mix(nod, -1.12, graze);
    nod = mix(nod, -0.02 + 0.14 * heave, bray);
    headM = aim(yaw, nod, look * (1.0 - bray) * 0.20 * sin(t * 0.9));

    jaw = 0.04 + bray * (0.36 + 0.20 * heave) + graze * 0.10 * (0.5 + 0.5 * sin(t * 9.0));
    float b = fract(time / 3.7);
    blink = max(step(0.955, b), bray * 0.75);
    swish = sin(time * 2.1) * 0.5 + sin(time * 3.4) * 0.25;

    for (int i = 0; i < 2; i++) {
        float s = i == 0 ? 1.0 : -1.0;
        float beat = time * 0.37 + float(i) * 0.43;
        float flick = exp(-fract(beat) * 9.0) * sin(fract(beat) * 60.0) * 0.35;
        float back = 0.10 + 0.10 * sin(time * 0.8 + s) + flick + bray * 0.75 + moving * 0.07 * sin(gait * 4.0 * PI + 1.5);
        float splay = 0.34 + 0.10 * sin(time * 0.6 + s * 2.0) + look * 0.12 + graze * 0.25;
        earTurn[i] = vec3(back, splay * s, 0.0);
    }
}

vec2 pick(vec2 a, vec2 b) { return a.x < b.x ? a : b; }

vec2 donkey(vec3 p) {
    float bound = box(p - vec3(0.25, 1.22, 0.0), vec3(1.5, 1.32, 0.72));
    if (bound > 0.25) return vec2(bound + 0.05, 0.0);

    vec3 b = p - vec3(0.0, bob, 0.0);
    float body = ellipsoid(b - vec3(-0.02, 1.20, 0.0), vec3(0.74, 0.37, 0.335));
    body = smin(body, ellipsoid(b - vec3(0.50, 1.23, 0.0), vec3(0.32, 0.36, 0.25)), 0.14);
    body = smin(body, ellipsoid(b - vec3(-0.56, 1.28, 0.0), vec3(0.34, 0.33, 0.285)), 0.14);
    float trunk = body;

    vec3 q = p; q.z *= 1.18;
    body = smin(body, bone(q, neckA - neckM[0] * 0.08, neckB, 0.27, 0.145), 0.16);

    float legs = 1e3, hoof = 1e3;
    for (int i = 0; i < 4; i++) {
        bool front = i >= 2;
        float thigh = bone(p, hip[i], knee[i], front ? 0.155 : 0.21, front ? 0.072 : 0.080);
        float shin = bone(p, knee[i], foot[i], 0.070, 0.046);
        float joint = length(p - foot[i]) - 0.062;
        body = smin(body, thigh, 0.12);
        legs = min(legs, smin(shin, joint, 0.05));
        vec3 h = p - foot[i];
        float c = cos(tip[i]), s = sin(tip[i]);
        h.xy = mat2(c, -s, s, c) * h.xy;
        h -= vec3(0.025, -0.075, 0.0);
        float r = 0.078 - h.y * 0.35;
        hoof = min(hoof, max((length(h.xz) - r) * 0.85, abs(h.y) - 0.045));
    }
    body = smin(body, legs, 0.06);

    vec3 h = (p - neckB) * headM;
    vec3 hz = h; hz.z *= 1.12;
    float skull = bone(hz, vec3(0.0, 0.0, 0.0), vec3(0.50, -0.045, 0.0), 0.165, 0.098);
    skull = smin(skull, ellipsoid(h - vec3(0.09, -0.065, 0.0), vec3(0.17, 0.155, 0.125)), 0.06);
    skull = smin(skull, ellipsoid(h - vec3(0.565, -0.045, 0.0), vec3(0.115, 0.098, 0.108)), 0.06);
    skull = smin(skull, ellipsoid(vec3(h.xy, abs(h.z)) - vec3(0.185, 0.085, 0.085), vec3(0.085, 0.045, 0.045)), 0.04);
    skull += 0.022 * smoothstep(0.045, 0.0, length(vec3(h.xy, abs(h.z)) - vec3(0.645, -0.015, 0.062)));

    vec3 j = h - vec3(0.10, -0.10, 0.0);
    float cj = cos(jaw), sj = sin(jaw);
    j.xy = mat2(cj, sj, -sj, cj) * j.xy;
    float chin = bone(j, vec3(0.02, -0.01, 0.0), vec3(0.44, -0.035, 0.0), 0.085, 0.056);
    body = smin(body, skull, 0.07);
    body = min(body, smin(chin, length(h - vec3(0.08, -0.10, 0.0)) - 0.09, 0.05));

    vec2 res = vec2(body, FUR);

    if (jaw > 0.12) {
        res = pick(res, vec2(box(h - vec3(0.610, -0.128, 0.0), vec3(0.014, 0.018, 0.042)) - 0.005, TOOTH));
        res = pick(res, vec2(box(j - vec3(0.470, 0.022, 0.0), vec3(0.013, 0.018, 0.034)) - 0.005, TOOTH));
        res = pick(res, vec2(ellipsoid(j - vec3(0.28, 0.035, 0.0), vec3(0.17, 0.028, 0.045)), PINK));
    }

    vec3 e = vec3(h.xy, abs(h.z)) - EYES;
    res = pick(res, vec2(length(e) - 0.050, blink > 0.5 ? FUR : EYE));

    for (int i = 0; i < 2; i++) {
        float s = i == 0 ? 1.0 : -1.0;
        vec3 r = h - vec3(-0.045, 0.115, s * 0.075);
        float a = earTurn[i].x + 0.15, k = earTurn[i].y;
        r.xy = mat2(cos(a), -sin(a), sin(a), cos(a)) * r.xy;
        r.yz = mat2(cos(k), -sin(k), sin(k), cos(k)) * r.yz;
        float along = clamp(r.y / 0.56, 0.0, 1.0);
        r.x -= 0.10 * along * along;
        float wide = 0.040 + 0.062 * sin(pow(along, 0.8) * PI * 0.93);
        float ear = length(vec3(r.x * 1.5, r.y - clamp(r.y, 0.0, 0.52), r.z)) - wide;
        float cup = length(vec3((r.x - 0.052) * 1.1, r.y - clamp(r.y, 0.10, 0.46), r.z)) - wide * 0.74;
        bool inner = cup < 0.014;
        ear = max(ear, -cup) * 0.62;
        res = pick(res, vec2(ear, along > 0.86 ? DARK : inner ? PINK : FUR));
    }

    vec3 n = (p - neckA) * neckM;
    float run = clamp(n.x, 0.05, 0.80);
    float crest = mix(0.25, 0.155, run / 0.74);
    float tuft = 0.055 + 0.018 * sin(n.x * 70.0);
    float mane = box(n - vec3(run, crest + 0.01, 0.0), vec3(0.01, tuft, 0.020)) - 0.012;
    mane = min(mane, ellipsoid(h - vec3(0.075, 0.165, 0.0), vec3(0.12, 0.045, 0.045)));
    res = pick(res, vec2(mane * 0.8, DARK));

    vec3 t0 = vec3(-0.86, 1.40 + bob, 0.0);
    vec3 t1 = t0 + vec3(-0.13, -0.28, 0.07 * swish);
    vec3 t2 = t1 + vec3(-0.02 - 0.05 * abs(swish), -0.36, 0.22 * swish);
    float tail = smin(bone(p, t0, t1, 0.045, 0.030), bone(p, t1, t2, 0.030, 0.024), 0.03);
    res = pick(res, vec2(tail, FUR));
    res = pick(res, vec2(bone(p, mix(t1, t2, 0.72), t2 + (t2 - t1) * 0.35, 0.040, 0.030) - 0.012, DARK));

    float cloth = max(trunk - 0.022, box(b - vec3(-0.06, 1.42, 0.0), vec3(0.29, 0.40, 0.6)));
    res = pick(res, vec2(cloth, CLOTH));
    res = pick(res, vec2(hoof, HOOF));
    res.x *= 0.9;
    return res;
}

float ground(vec2 x) {
    float off = abs(x.y);
    vec2 w = x + vec2(travel, 0.0);
    float rise = smoothstep(1.6, 9.0, off);
    return rise * (noise(w * 0.28) * 1.5 - 0.35) + smoothstep(0.9, 2.2, off) * noise(w * 1.3) * 0.10;
}

float cacti(vec3 p) {
    vec2 w = p.xz + vec2(travel, 0.0);
    vec2 id = floor(w / 4.5);
    float h = hash(id + 3.0);
    if (h < 0.55 || abs((id.y + 0.5) * 4.5) < 4.0) return 1.1;
    vec2 at = (id + 0.35 + 0.3 * vec2(hash(id + 7.0), hash(id + 9.0))) * 4.5;
    vec3 q = vec3(w.x - at.x, p.y - ground(at - vec2(travel, 0.0)), w.y - at.y);
    float turn = hash(id + 5.0) * PI;
    q.xz = mat2(cos(turn), -sin(turn), sin(turn), cos(turn)) * q.xz;
    float tall = 1.3 + 1.2 * hash(id + 1.0);
    float d = bone(q, vec3(0.0), vec3(0.0, tall, 0.0), 0.16, 0.14);
    d = min(d, bone(q, vec3(0.0, tall * 0.42, 0.0), vec3(0.42, tall * 0.50, 0.0), 0.09, 0.09));
    d = min(d, bone(q, vec3(0.42, tall * 0.50, 0.0), vec3(0.45, tall * 0.82, 0.0), 0.10, 0.09));
    d = min(d, bone(q, vec3(0.0, tall * 0.56, 0.0), vec3(-0.36, tall * 0.62, 0.0), 0.08, 0.08));
    d = min(d, bone(q, vec3(-0.36, tall * 0.62, 0.0), vec3(-0.38, tall * 0.88, 0.0), 0.09, 0.08));
    return min(d, 1.1);
}

vec2 scene(vec3 p) {
    vec2 res = donkey(p);
    res = pick(res, vec2((p.y - ground(p.xz)) * 0.75, SAND));
    if (abs(p.z) > 3.0 && p.y < 4.5) res = pick(res, vec2(cacti(p) * 0.9, CACTUS));
    return res;
}

vec3 normalAt(vec3 p, float e) {
    vec2 k = vec2(1.0, -1.0);
    return normalize(k.xyy * scene(p + k.xyy * e).x + k.yyx * scene(p + k.yyx * e).x
                   + k.yxy * scene(p + k.yxy * e).x + k.xxx * scene(p + k.xxx * e).x);
}

float shadow(vec3 p, vec3 l) {
    float t = 0.04, s = 1.0;
    for (int i = 0; i < 26; i++) {
        float d = donkey(p + l * t).x;
        s = min(s, 9.0 * d / t);
        if (s < 0.02 || t > 4.0) break;
        t += clamp(d, 0.03, 0.4);
    }
    return clamp(s, 0.0, 1.0);
}

vec3 shade(vec3 tint, float light, float d) {
    float i = floor(clamp(light, 0.0, 1.0) * 6.0 + d);
    if (i < 1.0) return mix(base.rgb, tint, 0.07);
    if (i < 2.0) return mix(base.rgb, tint, 0.24);
    if (i < 3.0) return mix(base.rgb, tint, 0.46);
    if (i < 4.0) return mix(base.rgb, tint, 0.72);
    if (i < 5.0) return tint;
    if (i < 6.0) return mix(tint, vec3(1.0), 0.28);
    return mix(tint, vec3(1.0), 0.62);
}

const vec3 SUN = vec3(-0.30, 0.17, -0.94);

vec3 sky(vec3 d, float dither) {
    float az = atan(d.x, -d.z);
    float up = d.y;
    vec3 s = normalize(SUN);
    float away = acos(clamp(dot(d, s), -1.0, 1.0));
    float ridge = 0.035 + 0.055 * smoothstep(0.42, 0.60, noise(vec2(az * 5.0 + travel * 0.004, 2.0)))
                + 0.030 * smoothstep(0.55, 0.62, noise(vec2(az * 11.0 + travel * 0.004, 8.0)));
    if (up < ridge) return shade(accent.rgb, 0.16 + 0.10 * smoothstep(ridge, 0.0, up), dither);
    if (away < 0.235) {
        float spots = noise(vec2(az, up) * 16.0 + 3.0) * 0.6 + noise(vec2(az, up) * 34.0) * 0.4;
        return shade(hot.rgb, 0.86 - 0.22 * smoothstep(0.48, 0.66, spots), dither);
    }
    float glow = 0.46 * exp(-max(up, 0.0) * 5.5) + 0.34 * exp(-(away - 0.235) * 5.0);
    float level = floor(glow * 6.0 + dither);
    if (level >= 1.0) return shade(mix(dust.rgb, accent.rgb, clamp(glow * 2.6, 0.0, 1.0)), glow, dither);
    vec2 g = vec2(az, asin(up)) * 42.0;
    vec2 id = floor(g);
    float h = hash(id);
    if (h > 0.90) {
        vec2 o = 0.25 + 0.5 * vec2(hash(id + 3.0), hash(id + 5.0));
        float tw = 0.7 + 0.3 * sin(time * (1.0 + 2.0 * hash(id + 1.0)) + h * 300.0);
        if (length(fract(g) - o) < 0.09 + 0.9 * (h - 0.90))
            return mix(base.rgb, mix(hot.rgb, cool.rgb, step(0.5, hash(id + 2.0))), floor(tw * 4.0) / 4.0);
    }
    return base.rgb;
}

void main() {
    vec2 cell = floor(qt_TexCoord0 * grid);
    vec2 uv = (cell + 0.5 - 0.5 * grid) / (0.5 * grid.y);
    uv.y = -uv.y;
    float dither = bayer(cell);

    float t = mod(time, LOOP), kind = mod(floor(time / LOOP), 2.0);
    float close = window(t, 25.5, 39.5, 3.0) * (kind < 0.5 ? 1.0 : 0.8) + window(t, 11.0, 18.0, 2.5) * kind;
    float swing = 0.25 + 0.85 * sin(time * 0.052 - 0.35);
    float a = mix(swing, 0.95 + 0.12 * sin(time * 0.2), close);
    float dist = mix(4.1 + 0.8 * sin(time * 0.043), 2.05, close);
    float high = mix(0.16 + 0.10 * sin(time * 0.037), 0.06, close);
    float low = kind * window(t, 27.0, 38.5, 2.0);
    vec3 target = mix(vec3(0.25 + 0.25 * sin(time * 0.06), 1.45, 0.0), vec3(0.95, 1.86 - 0.95 * low, 0.0), close);
    vec3 eye = target + dist * vec3(sin(a) * cos(high), sin(high), cos(a) * cos(high));
    eye.y = max(eye.y, 0.35);

    pose(eye, t, kind);

    vec3 fwd = normalize(target - eye);
    vec3 right = normalize(cross(fwd, vec3(0.0, 1.0, 0.0)));
    vec3 up = cross(right, fwd);
    vec3 dir = normalize(fwd * 1.75 + uv.x * right + uv.y * up);

    float s = 0.0;
    vec2 hit = vec2(1.0, 0.0);
    bool found = false;
    for (int i = 0; i < 130; i++) {
        vec3 p = eye + dir * s;
        hit = scene(p);
        if (hit.x < 0.0012 * s) { found = true; break; }
        s += hit.x;
        if (s > 42.0 || (p.y > 4.6 && dir.y > 0.0)) break;
    }

    vec3 col;
    if (!found) {
        col = sky(dir, dither);
    } else {
        vec3 p = eye + dir * s;
        int id = int(hit.y + 0.5);
        bool beast = id < SAND;
        vec3 n = normalAt(p, beast ? 0.004 : 0.02);
        vec3 key = normalize(vec3(0.50, 0.62, 0.60));
        vec3 sun = normalize(SUN + vec3(0.0, 0.12, 0.0));
        float lit = max(dot(n, key), 0.0);
        if (lit > 0.0 && p.y < 2.8 && abs(p.z) < 4.0) lit *= shadow(p + n * 0.02, key);
        float rim = pow(1.0 - max(dot(n, -dir), 0.0), 2.5) * smoothstep(-0.2, 0.6, dot(n, sun));
        float occ = clamp(0.35 + 0.65 * scene(p + n * 0.14).x / 0.14, 0.0, 1.0);
        float light = occ * (0.16 + 0.12 * n.y) + 0.56 * lit + 0.75 * rim;
        vec3 tint = fur.rgb;

        if (id == FUR) {
            vec3 b = p - vec3(0.0, bob, 0.0);
            vec3 h = (p - neckB) * headM;
            vec3 nk = (p - neckA) * neckM;
            bool onHead = h.x > -0.12 && length(h - vec3(0.27, 0.0, 0.0)) < 0.50;
            float grain = noise(vec2(b.x * 26.0 + b.z * 9.0, b.y * 13.0));
            light += (grain - 0.5) * 0.09;
            float ring = length(vec3(h.xy, abs(h.z)) - EYES);
            if (onHead && (h.x > 0.45 + 0.02 * grain || ring < 0.092)) {
                tint = hot.rgb; light = light * 0.95 + 0.12;
                if (length(vec3(h.xy, abs(h.z)) - vec3(0.655, -0.015, 0.060)) < 0.034) light = 0.05;
                if (ring < 0.07 && blink > 0.5 && abs(h.y - EYES.y + 0.012) < 0.011) light = 0.08;
                if (h.x > 0.45 && abs(h.y + 0.125) < 0.010 && jaw < 0.12) light *= 0.35;
            } else if (!onHead && nk.x < 0.1 && b.y < 0.97 && b.y > 0.80 && abs(b.x) < 0.48 && abs(b.z) < 0.26) {
                tint = hot.rgb; light = light * 0.9 + 0.08;
            } else if (!onHead) {
                bool spine = abs(b.z) < 0.035 && b.y > 1.4 && b.x < 0.5;
                bool cross = abs(b.x - 0.40 - 0.10 * (1.5 - b.y)) < 0.034 && b.y > 1.10 && b.y < 1.75;
                bool garter = b.y < 0.62 && b.y > 0.22 && fract(b.y * 8.5 + 0.4 * sin(b.x * 14.0)) < 0.28;
                if (spine || cross || garter) light *= 0.40;
            }
            light += 0.05;
        } else if (id == DARK) {
            light *= 0.38;
        } else if (id == HOOF) {
            light *= 0.50;
        } else if (id == PINK) {
            tint = dust.rgb; light *= 0.95;
        } else if (id == TOOTH) {
            tint = vec3(1.0); light = light * 0.6 + 0.35;
        } else if (id == EYE) {
            vec3 r = reflect(dir, n);
            light = dot(r, normalize(vec3(0.35, 0.75, 0.55) + 0.4 * -dir)) > 0.90 ? 1.0 : 0.06;
            tint = hot.rgb;
        } else if (id == CLOTH) {
            float x = p.x + 0.06;
            float down = abs(p.z) + (1.6 - p.y) * 0.8;
            float band = fract(down * 4.6);
            tint = band < 0.30 ? hot.rgb : band < 0.62 ? cool.rgb : accent.rgb;
            if (band > 0.62 && abs(fract(x * 7.0) - 0.5) + abs(band - 0.81) * 2.2 < 0.30) tint = hot.rgb;
            if (abs(x) > 0.262) tint = hot.rgb;
            light += 0.06;
        } else if (id == CACTUS) {
            tint = mix(cool.rgb, dust.rgb, 0.4);
            light = light * 0.55 + 0.35 * rim;
        } else if (id == SAND) {
            vec2 w = p.xz + vec2(travel, 0.0);
            float path = 1.0 - smoothstep(0.55, 0.95, abs(p.z) + 0.25 * noise(w * 2.0));
            tint = accent.rgb;
            light = light * 0.62 + 0.10 * path + 0.14 * (noise(w * vec2(1.4, 3.2)) - 0.5);
            float peb = hash(floor(w * 9.0));
            if (peb > 0.975) light += 0.10; else if (peb < 0.02) light -= 0.10;
            light *= 0.55 + 0.45 * min(1.0, 4.0 / max(s - 2.0, 1.0));
        }
        if (!beast) light = mix(light, 0.20, smoothstep(12.0, 40.0, s));
        col = shade(tint, light, dither);
    }
    col = floor(clamp(time / 1.8, 0.0, 1.0) * 1.0 + dither) >= 1.0 ? col : base.rgb;
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
