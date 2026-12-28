// Snow in the air: a box of flakes that goes with the camera; each flake falls and comes in again above
attribute vec3 in_Position;      // where in the box, 0 to 1
attribute vec4 in_Colour;        // red: its size, green: how it sways
attribute vec2 in_TextureCoord;  // the corner, -1 to 1
varying vec2 v_at;
varying float v_light;
uniform vec4 u_eye;              // place, time
uniform vec3 u_right;
uniform vec3 u_up;
void main()
{
    vec3 box = vec3(16.0, 16.0, 9.0), p = in_Position * box + vec3(sin(u_eye.w * (0.5 + in_Colour.g) + in_Position.y * 40.0) * 0.35, u_eye.w * 0.25, -u_eye.w * (0.7 + in_Colour.r * 0.8));
    p = u_eye.xyz + (fract((p - u_eye.xyz) / box + 0.5) - 0.5) * box;
    float far = length(p - u_eye.xyz);
    v_at = in_TextureCoord;
    v_light = smoothstep(0.7, 1.6, far) * smoothstep(8.0, 5.0, far);
    p += (u_right * in_TextureCoord.x + u_up * in_TextureCoord.y) * (0.010 + 0.016 * in_Colour.r);
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(p, 1.0);
}
