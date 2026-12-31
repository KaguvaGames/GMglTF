// The demo's stage: beams of light from where the sun is in the picture
precision highp float;
uniform vec4 u_sun; // its place in the picture, from which brightness on, length
varying vec2 v_uv;
varying vec4 v_color;
varying vec3 v_world;
void main()
{
    vec2 way = (u_sun.xy - v_uv) * u_sun.w / 28.0, at = v_uv;
    vec3 c = vec3(0.0);
    float fade = 1.0;
    at += way * fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453);
    for (int i = 0; i < 28; i++)
    {
        vec3 t = texture2D(gm_BaseTexture, clamp(at, 0.002, 0.998)).rgb;
        c += t * smoothstep(u_sun.z, 1.0, dot(t, vec3(0.35, 0.45, 0.2))) * fade;
        fade *= 0.955;
        at += way;
    }
    gl_FragColor = vec4(c / 16.0, 1.0) * v_color;
}
