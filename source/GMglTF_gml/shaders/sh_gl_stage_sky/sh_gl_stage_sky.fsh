// The demo's stage: the sky, on a wall far away
precision highp float;
uniform vec3 u_eye;
uniform vec3 u_day;
uniform vec3 u_gold;
uniform vec3 u_low;
uniform vec3 u_high;
uniform vec4 u_more; // stars, time, clouds
varying vec2 v_uv;
varying vec4 v_color;
varying vec3 v_world;
vec3 heaven(vec3 d) // the sky, and the haze in front of it
{
    float up = max(d.z, 0.0), warm = pow(0.5 + 0.5 * dot(normalize(vec3(d.xy, 0.001)), normalize(vec3(-u_day.xy, 0.001))), 2.0);
    vec3 low = mix(u_low, u_low * vec3(1.55, 1.06, 0.72), warm);
    vec3 c = mix(low, u_high, 1.0 - exp(-up * 4.0));
    float s = max(0.0, dot(d, -u_day));
    return c + u_gold * (pow(s, 6.0) * 0.08 + pow(s, 60.0) * 0.22);
}
vec3 film(vec3 c)
{
    c = clamp(c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
    return pow(c, vec3(1.0 / 2.2));
}
float chance(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float soft(vec2 p)
{
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(chance(vec3(i, 1.0)), chance(vec3(i + vec2(1.0, 0.0), 1.0)), f.x), mix(chance(vec3(i + vec2(0.0, 1.0), 1.0)), chance(vec3(i + 1.0, 1.0)), f.x), f.y);
}
void main()
{
    vec3 d = normalize(v_world - u_eye);
    vec3 c = heaven(d);
    float s = dot(d, -u_day);
    if (u_more.z > 0.0 && d.z > 0.01)
    {
        vec2 p = d.xy / (d.z + 0.12) * 1.6 + u_more.y * vec2(0.012, 0.005);
        float k = soft(p) * 0.5 + soft(p * 2.1 + 3.0) * 0.27 + soft(p * 4.3 + 9.0) * 0.15 + soft(p * 8.9) * 0.08;
        float thick = smoothstep(0.50, 0.78, k) * smoothstep(0.02, 0.22, d.z) * u_more.z;
        c = mix(c, u_low * 0.9 + u_gold * (0.22 + 0.35 * pow(max(0.0, s), 4.0)), thick);
    }
    c += u_gold * 12.0 * smoothstep(0.9990, 0.9994, s) * step(0.0, d.z + 0.01);
    vec3 g = d * 190.0, cell = floor(g);
    float star = chance(cell);
    if (star > 0.9965) c += vec3(0.9, 0.95, 1.1) * u_more.x * smoothstep(0.42, 0.0, length(g - cell - 0.5)) * (0.4 + 400.0 * (star - 0.9965)) * smoothstep(0.02, 0.25, d.z);
    gl_FragColor = vec4(film(c), 1.0);
}
