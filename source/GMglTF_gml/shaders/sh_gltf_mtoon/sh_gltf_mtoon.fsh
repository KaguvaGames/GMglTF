// VRM characters: lit and shade colour with a sharp edge between them, light around, a rim, a picture for shine, light of its own, outline
precision highp float;
uniform vec3 u_eye;
uniform vec3 u_sun;        // where the light goes
uniform vec3 u_sun_color;
uniform vec3 u_sky_color;
uniform vec4 u_color;
uniform vec3 u_shade;
uniform vec4 u_toon;       // where the shade begins, how sharp, how even the light around is, 1: without light
uniform vec4 u_emissive;   // colour, alpha below which nothing is drawn
uniform vec4 u_rim;        // colour, power
uniform vec2 u_rim_more;   // lift, how much light counts
uniform vec3 u_matcap;
uniform vec4 u_line;       // outline's colour, 0: no outline, else 1 + how much light counts
uniform vec4 u_uv;         // size, offset
uniform vec2 u_uv_turn;
uniform vec4 u_pictures;   // is there one for: shade, own light, shine, rim
uniform vec4 u_rect0;
uniform vec4 u_rect1;
uniform vec4 u_rect2;
uniform vec4 u_rect3;
uniform vec4 u_rect4;
uniform sampler2D u_shade_map;
uniform sampler2D u_emissive_map;
uniform sampler2D u_matcap_map;
uniform sampler2D u_rim_map;
varying vec3 v_world;
varying vec3 v_normal;
varying vec2 v_uv;

vec3 to_light(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }

void main()
{
    vec2 q = v_uv - 0.5;
    q = vec2(q.x * u_uv_turn.x - q.y * u_uv_turn.y, q.x * u_uv_turn.y + q.y * u_uv_turn.x) + 0.5;
    q = q * u_uv.xy + u_uv.zw;
    // a picture that fills its texture page may repeat; one on a page with others is cut out of it
    vec2 cut = fract(q);
    vec4 t = texture2D(gm_BaseTexture, u_rect0.xy + (u_rect0.z > 0.999 && u_rect0.w > 0.999 ? q : cut) * u_rect0.zw);
    float alpha = t.a * u_color.a;
    if (alpha < u_emissive.a) discard;
    vec3 lit = to_light(t.rgb) * u_color.rgb;
    vec3 shade = u_shade;
    if (u_pictures.x > 0.5) shade *= to_light(texture2D(u_shade_map, u_rect1.xy + (u_rect1.z > 0.999 && u_rect1.w > 0.999 ? q : cut) * u_rect1.zw).rgb);
    vec3 eye = normalize(u_eye - v_world);
    vec3 n = normalize(v_normal);
    if (u_line.a < 0.5 && dot(n, eye) < -0.2) n = -n; // the back of a two-sided face
    float s = dot(n, -u_sun) + u_toon.x;
    s = clamp((s + 1.0 - u_toon.y) / (2.0 - 2.0 * u_toon.y), 0.0, 1.0);
    vec3 c = mix(shade, lit, s) * u_sun_color;
    vec3 around = u_sky_color * mix(1.0 + 0.35 * n.z, 1.0, u_toon.z);
    c += around * lit;
    vec3 light = u_sun_color * s + around;
    vec3 rim = vec3(0.0);
    if (u_pictures.z > 0.5)
    {
        vec3 side = normalize(vec3(eye.y, -eye.x, 0.0001));
        vec3 up = cross(side, eye);
        up *= up.z < 0.0 ? -1.0 : 1.0;
        vec2 m = vec2(-dot(side, n), -dot(up, n)) * 0.495 + 0.5;
        rim = u_matcap * to_light(texture2D(u_matcap_map, u_rect3.xy + m * u_rect3.zw).rgb);
    }
    rim += u_rim.rgb * pow(clamp(1.0 - dot(n, eye) + u_rim_more.x, 0.0, 1.0), u_rim.a);
    if (u_pictures.w > 0.5) rim *= to_light(texture2D(u_rim_map, u_rect4.xy + cut * u_rect4.zw).rgb);
    rim *= mix(vec3(1.0), light, u_rim_more.y);
    vec3 own = u_emissive.rgb;
    if (u_pictures.y > 0.5) own *= to_light(texture2D(u_emissive_map, u_rect2.xy + (u_rect2.z > 0.999 && u_rect2.w > 0.999 ? q : cut) * u_rect2.zw).rgb);
    c += rim + own;
    if (u_toon.w > 0.5) c = lit;
    if (u_line.a > 0.5) c = u_line.rgb * mix(vec3(1.0), c, u_line.a - 1.0);
    gl_FragColor = vec4(pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)), alpha);
}
