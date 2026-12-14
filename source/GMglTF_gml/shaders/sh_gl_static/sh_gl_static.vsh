// GMglTF demo: static meshes (GltfVertex.Basic: position, normal, colour, texcoord)
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;

varying vec3 v_normal;
varying vec4 v_colour;
varying vec2 v_uv;

void main()
{
    vec4 world = gm_Matrices[MATRIX_WORLD] * vec4(in_Position, 1.0);
    gl_Position = gm_Matrices[MATRIX_PROJECTION] * gm_Matrices[MATRIX_VIEW] * world;
    v_normal = (gm_Matrices[MATRIX_WORLD] * vec4(in_Normal, 0.0)).xyz;
    v_colour = in_Colour;
    v_uv = in_TextureCoord;
}
