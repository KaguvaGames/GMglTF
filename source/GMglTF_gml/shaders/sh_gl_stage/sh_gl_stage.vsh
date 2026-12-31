// The demo's stage: things in the light of a sun
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;
uniform vec4 u_light[4];  // the world -> place in the shadow map and depth
uniform vec4 u_wind;      // time, strength, how far outside the shadow is looked up, 1: plants
varying vec2 v_uv;
varying vec4 v_color;
varying vec3 v_world;
varying vec3 v_light;
varying vec3 v_normal;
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
    v_uv = in_TextureCoord;
    v_color = in_Colour;
    v_normal = normalize((gm_Matrices[MATRIX_WORLD] * vec4(nn, 0.0)).xyz);
    v_world = w;
    w += v_normal * u_wind.z;
    v_light = (w.x * u_light[0] + w.y * u_light[1] + w.z * u_light[2] + u_light[3]).xyz;
}
