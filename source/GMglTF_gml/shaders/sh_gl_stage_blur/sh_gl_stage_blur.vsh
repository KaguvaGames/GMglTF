attribute vec3 in_Position;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;
varying vec2 v_uv;
varying vec4 v_color;
varying vec3 v_world;
void main()
{
    v_uv = in_TextureCoord;
    v_color = in_Colour;
    v_world = in_Position;
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position, 1.0);
}
