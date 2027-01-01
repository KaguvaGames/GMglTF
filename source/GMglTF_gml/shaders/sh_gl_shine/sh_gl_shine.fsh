precision highp float;
uniform vec4 u_r0;        // where each picture is on its texture page
uniform vec4 u_r1;
uniform vec4 u_r2;
uniform vec4 u_r3;
uniform vec4 u_has;       // has metal and roughness, bumps, light of its own; how strong that light is
uniform vec4 u_turn;      // the lamps of the studio turn (cos, sin); one pixel of the shadow map
uniform vec3 u_eye;
uniform vec3 u_day;
uniform vec3 u_gold;
uniform vec3 u_glow;      // the colour of the wall behind
uniform sampler2D u_rough_map;
uniform sampler2D u_bump_map;
uniform sampler2D u_glow_map;
uniform sampler2D u_map;
varying vec2 v_uv;
varying vec3 v_world;
varying vec3 v_normal;
varying vec4 v_tangent;
varying vec3 v_light;
float depth_of(vec4 c) { return dot(c.rgb, vec3(1.0, 1.0 / 255.0, 1.0 / 65025.0)); }
float box(vec3 d, vec3 mid, vec3 side, vec2 size, float soft)
{
    vec3 up = cross(mid, side);
    float f = dot(d, mid);
    vec2 p = vec2(dot(d, side), dot(d, up)) / max(f, 0.05);
    vec2 e = smoothstep(size + soft, size - soft, abs(p));
    return e.x * e.y * step(0.05, f);
}
vec3 studio(vec3 d, float rough) // long lamps around and above, a dark floor
{
    vec3 q = vec3(d.x * u_turn.x - d.y * u_turn.y, d.x * u_turn.y + d.y * u_turn.x, d.z);
    float soft = 0.03 + rough * 0.9;
    float less = 1.0 / (1.0 + rough * 2.2);
    vec3 c = mix(u_glow * 0.55, u_glow * 0.16 + vec3(0.05, 0.055, 0.07), smoothstep(-0.1, 0.9, q.z));
    c = mix(vec3(0.14, 0.11, 0.09) * 0.8, c, smoothstep(-0.25 - rough * 0.4, 0.05 + rough * 0.4, q.z));
    c += vec3(6.5, 6.2, 5.8) * less * box(q, vec3(0.0, 0.0, 1.0), vec3(1.0, 0.0, 0.0), vec2(0.35, 1.0), soft);
    c += vec3(5.0, 5.4, 6.2) * less * box(q, vec3(0.80, 0.0, 0.60), vec3(0.0, 1.0, 0.0), vec2(0.16, 0.75), soft);
    c += vec3(5.6, 4.4, 3.0) * less * box(q, vec3(-0.90, 0.0, 0.436), vec3(0.0, 1.0, 0.0), vec2(0.30, 0.55), soft);
    c += vec3(3.2, 3.2, 3.4) * less * box(q, vec3(0.0, 0.92, 0.392), vec3(1.0, 0.0, 0.0), vec2(0.60, 0.10), soft);
    return c;
}
void main()
{
    vec3 base = pow(texture2D(gm_BaseTexture, u_r0.xy + v_uv * u_r0.zw).rgb, vec3(2.2));
    vec3 orm = u_has.x > 0.5 ? texture2D(u_rough_map, u_r1.xy + v_uv * u_r1.zw).rgb : vec3(1.0, 0.7, 0.0);
    vec3 n = normalize(v_normal);
    if (u_has.y > 0.5)
    {
        vec3 b = texture2D(u_bump_map, u_r2.xy + v_uv * u_r2.zw).rgb * 2.0 - 1.0;
        vec3 t = normalize(v_tangent.xyz - n * dot(n, v_tangent.xyz));
        vec3 s = cross(n, t) * v_tangent.w;
        n = normalize(t * b.x + s * b.y + n * b.z);
    }
    float rough = clamp(orm.g, 0.05, 1.0);
    float metal = orm.b;
    vec3 eye = normalize(u_eye - v_world);
    float nv = clamp(dot(n, eye), 0.001, 1.0);
    vec3 f0 = mix(vec3(0.04), base, metal);
    vec3 own = base * (1.0 - metal);
    // how much of the surroundings comes back (Karis' approximation)
    vec4 r = rough * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04);
    float a4 = min(r.x * r.x, exp2(-9.28 * nv)) * r.x + r.y;
    vec2 ab = vec2(-1.04, 1.04) * a4 + r.zw;
    vec3 back = studio(reflect(-eye, n), rough) * (f0 * ab.x + ab.y);
    vec3 around = own * (studio(n, 1.0) * 0.75 + vec3(0.10));
    // the sun, with shadows
    float shade = 0.0;
    for (int y = 0; y < 3; y++) for (int x = 0; x < 3; x++) shade += step(v_light.z - 0.0016, depth_of(texture2D(u_map, v_light.xy + (vec2(float(x), float(y)) - 1.0) * u_turn.z)));
    shade /= 9.0;
    vec3 l = -u_day;
    vec3 h = normalize(l + eye);
    float nl = max(0.0, dot(n, l));
    float nh = max(0.0, dot(n, h));
    float aa = rough * rough;
    float a2 = aa * aa;
    float d = nh * nh * (a2 - 1.0) + 1.0;
    float k = aa * 0.5;
    vec3 fr = f0 + (1.0 - f0) * pow(1.0 - max(0.0, dot(h, eye)), 5.0);
    vec3 spec = fr * a2 / (3.1416 * d * d) * 0.25 / ((nv * (1.0 - k) + k) * (nl * (1.0 - k) + k));
    vec3 c = back + around + (own * 0.9 + min(spec, vec3(6.0))) * u_gold * nl * shade;
    if (u_has.z > 0.5) c += pow(texture2D(u_glow_map, u_r3.xy + v_uv * u_r3.zw).rgb, vec3(2.2)) * u_has.w;
    c = clamp(c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
    gl_FragColor = vec4(pow(c, vec3(1.0 / 2.2)), 1.0);
}
