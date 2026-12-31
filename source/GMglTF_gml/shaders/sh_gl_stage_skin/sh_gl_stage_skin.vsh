// The demo's stage: things in the light of a sun, with a skin
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;
attribute vec4 in_Colour1;        // joint numbers
attribute vec4 in_TextureCoord1;  // joint weights
uniform vec4 u_joints[192];
uniform vec4 u_light[4];  // the world -> place in the shadow map and depth
uniform vec4 u_wind;      // time, strength, how far outside the shadow is looked up, 1: plants
varying vec2 v_uv;
varying vec4 v_color;
varying vec3 v_world;
varying vec3 v_light;
varying vec3 v_normal;
void main()
{
    vec4 w0 = in_TextureCoord1;
    vec4 j = floor(in_Colour1 * 255.0 + 0.5) * 3.0;
    ivec4 i = ivec4(int(j.x), int(j.y), int(j.z), int(j.w));
    vec4 a = u_joints[i.x] * w0.x + u_joints[i.y] * w0.y + u_joints[i.z] * w0.z + u_joints[i.w] * w0.w;
    vec4 b = u_joints[i.x + 1] * w0.x + u_joints[i.y + 1] * w0.y + u_joints[i.z + 1] * w0.z + u_joints[i.w + 1] * w0.w;
    vec4 c = u_joints[i.x + 2] * w0.x + u_joints[i.y + 2] * w0.y + u_joints[i.z + 2] * w0.z + u_joints[i.w + 2] * w0.w;
    vec4 q = vec4(in_Position, 1.0);
    vec4 p = vec4(dot(a, q), dot(b, q), dot(c, q), 1.0);
    vec3 nn = vec3(dot(a.xyz, in_Normal), dot(b.xyz, in_Normal), dot(c.xyz, in_Normal));
    vec3 w = (gm_Matrices[MATRIX_WORLD] * p).xyz;
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * p;
    v_uv = in_TextureCoord;
    v_color = in_Colour;
    v_normal = normalize((gm_Matrices[MATRIX_WORLD] * vec4(nn, 0.0)).xyz);
    v_world = w;
    w += v_normal * u_wind.z;
    v_light = (w.x * u_light[0] + w.y * u_light[1] + w.z * u_light[2] + u_light[3]).xyz;
}
