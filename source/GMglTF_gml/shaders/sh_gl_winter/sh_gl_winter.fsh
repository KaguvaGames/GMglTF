// The winter night of the demo: the moon, lanterns, snow, northern lights. The same for models, for skinned models and for what the demo builds
precision highp float;
varying vec3 v_world;
varying vec3 v_normal;
varying vec4 v_colour;
varying vec2 v_uv;
uniform vec4 u_base;
uniform vec4 u_uvrect;
uniform vec4 u_emrect;
uniform vec4 u_params;     // x: has a texture, y: has an emissive texture
uniform vec4 u_kind;       // 0 model, 1 ground, 2 trees, 3 sky, 4 a halo; time; up
uniform vec3 u_eye;
uniform vec4 u_lamp[6];    // the nearest lanterns: place, how bright
uniform vec4 u_fox[5];     // where the foxes are: their shadows
uniform sampler2D u_emissive_tex;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p)
{
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec3 heaven(vec3 d)
{
    float up = max(d.z, 0.0);
    vec3 c = mix(vec3(0.060, 0.105, 0.200), vec3(0.010, 0.018, 0.055), smoothstep(0.0, 0.6, up));
    // stars
    vec2 at = d.xy / (0.35 + up) * 60.0, id = floor(at);
    float star = step(0.965, hash(id)) * smoothstep(0.35, 0.05, length(fract(at) - 0.5));
    c += vec3(0.8, 0.9, 1.0) * star * (0.5 + 0.5 * sin(u_kind.y * 3.0 + hash(id + 9.0) * 50.0)) * smoothstep(0.05, 0.3, up);
    // northern lights: curtains that hang along two wandering lines
    float a = atan(d.x, d.y);
    vec2 way = d.xy / max(length(d.xy), 0.001);     // noise of the direction, not of the angle: no seam behind
    for (int i = 0; i < 2; i++)
    {
        float k = float(i), low = 0.20 + 0.16 * k + 0.09 * sin(a * (3.0 + k) + u_kind.y * 0.20 + k * 2.0) + 0.05 * noise(way * 6.0 + vec2(k * 9.0, u_kind.y * 0.15));
        float h = up - low, rays = 0.45 + 0.75 * noise(way * 46.0 + u_kind.y * 0.4 + k * 31.0) * noise(way * 11.0 - u_kind.y * 0.2 + k * 5.0);
        float s = smoothstep(-0.015, 0.02, h) * exp(-h * 7.5) * rays;
        c += mix(vec3(0.10, 1.00, 0.50), vec3(0.62, 0.20, 0.95), smoothstep(0.02, 0.28, h)) * s * (0.85 - 0.25 * k);
    }
    return c;
}
void main()
{
    vec3 p = v_world, to = u_eye - p;
    float far = length(to);
    to /= far;
    if (u_kind.x > 3.5)
    {
        float r = length(v_uv);
        gl_FragColor = vec4(vec3(1.0, 0.56, 0.20) * (pow(max(1.0 - r, 0.0), 3.0) * 0.55 + smoothstep(0.10, 0.0, r) * 0.8), 1.0);
        return;
    }
    if (u_kind.x > 2.5) { gl_FragColor = vec4(heaven(-to), 1.0); return; }
    vec3 n = normalize(v_normal), base = u_base.rgb * v_colour.rgb, shine = vec3(0.0);
    float gloss = 0.0;
    if (u_params.x > 0.5) base *= texture2D(gm_BaseTexture, u_uvrect.xy + fract(v_uv) * (u_uvrect.zw - u_uvrect.xy)).rgb;
    if (u_params.y > 0.5) shine = texture2D(u_emissive_tex, u_emrect.xy + fract(v_uv) * (u_emrect.zw - u_emrect.xy)).rgb;
    float shadow = 1.0;
    if (u_kind.x > 0.5 && u_kind.x < 1.5)
    {
        float a = noise(p.xy * 1.7), b = noise(p.xy * 7.0), e = 0.06;
        n = normalize(n + vec3((noise(p.xy * 3.0 + vec2(e, 0.0)) - noise(p.xy * 3.0)) / e, (noise(p.xy * 3.0 + vec2(0.0, e)) - noise(p.xy * 3.0)) / e, 0.0) * 0.10);
        base = vec3(0.80, 0.86, 0.95) * (0.86 + 0.10 * a + 0.08 * b);
        for (int i = 0; i < 5; i++) shadow *= 1.0 - 0.62 * u_fox[i].w * exp(-dot(p.xy - u_fox[i].xy, p.xy - u_fox[i].xy) * 5.5);
        gloss = 1.0;
    }
    else if (u_kind.x > 1.5)
    {
        // snow lies on what looks up
        float snow = smoothstep(0.30, 0.62, n.z + (noise(p.xy * 5.0 + p.z * 3.0) - 0.5) * 0.7) * v_colour.a;
        base = mix(base * (0.7 + 0.6 * noise(vec2(p.x + p.y, p.z) * 9.0)), vec3(0.80, 0.86, 0.95), snow);
    }
    vec3 moon = normalize(vec3(-0.45, 0.35, 0.80)), sky = vec3(0.10, 0.17, 0.30) + vec3(0.02, 0.11, 0.07) * max(n.z, 0.0);
    vec3 c = base * shadow * (sky * (0.65 + 0.35 * n.z) + vec3(0.20, 0.27, 0.42) * max(dot(n, moon), 0.0));
    for (int i = 0; i < 6; i++)
    {
        vec3 l = u_lamp[i].xyz - p;
        float d2 = dot(l, l);
        l /= sqrt(d2);
        c += base * shadow * vec3(1.0, 0.52, 0.20) * u_lamp[i].w * (0.25 + 0.95 * max(dot(n, l), 0.0)) / (0.6 + d2 * 0.22);
    }
    // the moon behind the fur, and grains of snow that glitter
    if (u_kind.x < 0.5) c += vec3(0.30, 0.42, 0.62) * pow(1.0 - max(dot(n, to), 0.0), 3.0) * 0.8;
    if (gloss > 0.5)
    {
        vec2 id = floor(p.xy * 80.0);
        id = fract(id * vec2(0.7548, 0.5698)) * 61.0;     // no rows of grains
        float g = step(0.985, hash(id)) * pow(abs(sin(hash(id + 3.0) * 40.0 + dot(u_eye.xy, vec2(3.1, 2.3)) + u_kind.y)), 12.0);
        c += (c * 5.0 + 0.05) * g * smoothstep(12.0, 1.0, far);
    }
    c += shine * vec3(1.5, 1.1, 0.7);
    c = mix(c, vec3(0.055, 0.095, 0.180), 1.0 - exp(-far * far * 0.00055));
    gl_FragColor = vec4(c, 1.0);
}
