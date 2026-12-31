// The demo's stage: how far from the sun things are
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;
uniform vec4 u_light[4];
uniform vec4 u_wind;
varying vec2 v_uv;
varying float v_depth;
void main()
{
    vec4 p = vec4(in_Position, 1.0);
    vec3 nn = in_Normal;
    if (u_wind.w > 0.5) // plants: the colour says how much they move, how dark their place is and a change of their own
    {
        vec3 o = (gm_Matrices[MATRIX_WORLD] * p).xyz;
        float s = sin(u_wind.x * 1.7 + o.x * 0.55 + o.y * 0.35) + 0.5 * sin(u_wind.x * 4.1 + o.x * 1.9 - o.y * 1.3);
        p.xy += vec2(0.10, 0.06) * s * in_Colour.r * u_wind.y;
    }
    vec3 w = (gm_Matrices[MATRIX_WORLD] * p).xyz;
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * p;
    v_uv = in_TextureCoord + nn.xy * 0.0 + in_Colour.xy * 0.0;
    v_depth = (w.x * u_light[0] + w.y * u_light[1] + w.z * u_light[2] + u_light[3]).z;
}
