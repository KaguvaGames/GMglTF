precision highp float;
uniform vec4 u_rect;      // the picture's place on its texture page
uniform vec4 u_tint;
uniform vec4 u_shine;     // light of its own (times the picture); below which alpha nothing is drawn
uniform vec4 u_kind;      // 1: plants, how much light comes through, 1: no picture, 1: colours of the corners
uniform vec3 u_eye;
uniform vec3 u_day;       // where the sun's light goes
uniform vec3 u_gold;      // the sun's colour
uniform vec3 u_low;       // the sky at the horizon
uniform vec3 u_high;      // the sky above
uniform vec4 u_more;      // height of the ground (for the light from below), 1: smooth shadows, one pixel of the shadow map, 1 / length of the haze
uniform vec3 u_lamp_at;   // one lamp
uniform vec3 u_lamp;      // its colour
uniform sampler2D u_map;
varying vec2 v_uv;
varying vec4 v_color;
varying vec3 v_world;
varying vec3 v_light;
varying vec3 v_normal;
float depth_of(vec4 c) { return dot(c.rgb, vec3(1.0, 1.0 / 255.0, 1.0 / 65025.0)); }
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
void main()
{
    vec4 t = u_kind.z > 0.5 ? vec4(1.0) : texture2D(gm_BaseTexture, u_rect.xy + v_uv * u_rect.zw);
    if (t.a < u_shine.w) discard;
    vec3 base = pow(t.rgb, vec3(2.2)) * u_tint.rgb;
    float corner = 1.0;
    if (u_kind.x > 0.5) { corner = v_color.g; base *= 0.70 + 0.6 * v_color.b; }
    else if (u_kind.w > 0.5) base *= pow(v_color.rgb, vec3(2.2));
    vec3 to = u_eye - v_world;
    float far = length(to);
    vec3 eye = to / far;
    vec3 n = normalize(v_normal);
    if (dot(n, eye) < -0.15 && u_kind.x < 0.5) n = -n; // the back of a thin thing
    if (dot(n, eye) < 0.0 && u_kind.x > 0.5) n = normalize(n + vec3(0.0, 0.0, 0.6));
    float side = -dot(n, u_day), diffuse = max(0.0, side), through = max(0.0, -side) * u_kind.y;
    float shade = 0.0;
    vec2 place = v_light.xy / u_more.z - 0.5, part = fract(place), start = (floor(place) - 0.5) * u_more.z;
    float depth = v_light.z - 0.0010 - 0.0015 * (1.0 - diffuse);
    if (u_more.y > 0.5)
    {
        for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++)
        {
            float w = (x == 0 ? 1.0 - part.x : (x == 3 ? part.x : 1.0)) * (y == 0 ? 1.0 - part.y : (y == 3 ? part.y : 1.0));
            shade += w * step(depth, depth_of(texture2D(u_map, start + vec2(float(x), float(y)) * u_more.z)));
        }
        shade /= 9.0;
    }
    else shade = step(depth, depth_of(texture2D(u_map, v_light.xy)));
    vec2 rim = smoothstep(vec2(0.5), vec2(0.42), abs(v_light.xy - 0.5));
    shade = mix(1.0, shade, rim.x * rim.y);
    vec3 sky = u_high * (0.80 + 0.40 * n.z) + u_low * (0.40 - 0.10 * n.z);
    sky += vec3(0.10, 0.13, 0.05) * max(0.0, -n.z + 0.2) * u_gold * 0.35; // light from the ground
    vec3 c = base * (sky * 1.15 * corner + u_gold * (diffuse + through * vec3(0.85, 1.0, 0.45)) * shade * 1.5);
    vec3 lamp = u_lamp_at - v_world;
    float len = length(lamp);
    c += base * u_lamp * (0.35 + 0.65 * max(0.0, dot(n, lamp / len))) / (1.0 + len * len * 0.35);
    c += u_gold * shade * pow(1.0 - max(0.0, dot(n, eye)), 4.0) * max(0.0, dot(-eye, -u_day)) * 0.18 * step(u_kind.x, 0.5); // the sun behind it: a bright edge
    c += pow(t.rgb, vec3(2.2)) * u_shine.rgb;
    float haze = 1.0 - exp(-pow(far * u_more.w, 1.5));
    c = mix(c, heaven(-eye), haze);
    gl_FragColor = vec4(film(c), t.a * u_tint.a);
}
