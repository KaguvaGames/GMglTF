precision highp float;
uniform vec4 u_rect;
uniform vec4 u_cut;       // the plane: which way it looks (xyz), and where
uniform vec4 u_mode;      // 0: the picture's side, 1: the lines' side; how wide a line is; time; how bright
uniform vec3 u_eye;
uniform vec3 u_day;
varying vec2 v_uv;
varying vec3 v_edge;
varying vec3 v_world;
varying vec3 v_normal;
void main()
{
    float side = dot(v_world, u_cut.xyz) - u_cut.w; // over 0: still lines
    vec3 eye = normalize(u_eye - v_world);
    vec3 n = normalize(v_normal);
    float rim = 1.0 - abs(dot(n, eye));
    float hot = exp(-abs(side) * 16.0);
    if (u_mode.x < 0.5)
    {
        if (side > 0.0) discard;
        vec3 base = pow(texture2D(gm_BaseTexture, u_rect.xy + v_uv * u_rect.zw).rgb, vec3(2.2));
        float light = max(0.0, -dot(n, u_day)), back = pow(rim, 3.0);
        vec3 c = base * (vec3(0.20, 0.24, 0.36) * (0.7 + 0.4 * n.z) + vec3(1.15, 1.05, 0.95) * light) + vec3(0.25, 0.60, 1.0) * back * 0.55;
        c += vec3(0.5, 1.7, 2.4) * hot * 0.8;
        c = clamp(c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
        gl_FragColor = vec4(pow(c, vec3(1.0 / 2.2)), 1.0);
    }
    else
    {
        if (side <= 0.0) discard;
        float edge = min(v_edge.x, min(v_edge.y, v_edge.z));
        float line = 1.0 - smoothstep(u_mode.y * 0.45, u_mode.y, edge);
        float bands = 0.75 + 0.25 * sin(v_world.z * 140.0 - u_mode.z * 7.0);
        vec3 c = vec3(0.10, 0.52, 0.95) * (line * 0.85 + 0.05 * bands + pow(rim, 2.5) * 0.30) + vec3(0.6, 1.0, 1.0) * hot * (0.25 + line);
        gl_FragColor = vec4(c * u_mode.w, 1.0);
    }
}
