// A model's whole material: colour, metal, roughness, bumps and light of its own. Vertices: GltfVertex.Basic | GltfVertex.Tangent
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;
attribute vec4 in_TextureCoord1; // the tangent, and the side of the third direction
uniform vec4 u_light[4];
varying vec2 v_uv;
varying vec3 v_world;
varying vec3 v_normal;
varying vec4 v_tangent;
varying vec3 v_light;
void main()
{
    vec4 p = vec4(in_Position, 1.0);
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * p;
    v_world = (gm_Matrices[MATRIX_WORLD] * p).xyz;
    v_normal = normalize((gm_Matrices[MATRIX_WORLD] * vec4(in_Normal, 0.0)).xyz);
    v_tangent = vec4(normalize((gm_Matrices[MATRIX_WORLD] * vec4(in_TextureCoord1.xyz, 0.0)).xyz), in_TextureCoord1.w);
    v_uv = in_TextureCoord;
    vec3 w = v_world + v_normal * 0.012;
    v_light = (w.x * u_light[0] + w.y * u_light[1] + w.z * u_light[2] + u_light[3]).xyz;
}
