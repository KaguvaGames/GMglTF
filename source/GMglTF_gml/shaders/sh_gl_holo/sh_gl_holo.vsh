// What is in a model file: its triangles as lines, or its picture, on both sides of a plane. Vertices: GltfVertex.Skinned;
// the colour holds how far each corner is from the triangle's three edges
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;
attribute vec4 in_Colour1;
attribute vec4 in_TextureCoord1;
uniform vec4 u_joints[192];
varying vec2 v_uv;
varying vec3 v_edge;
varying vec3 v_world;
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
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * p;
    v_uv = in_TextureCoord;
    v_edge = in_Colour.rgb;
    v_world = (gm_Matrices[MATRIX_WORLD] * p).xyz;
    v_normal = normalize((gm_Matrices[MATRIX_WORLD] * vec4(nn, 0.0)).xyz);
}
