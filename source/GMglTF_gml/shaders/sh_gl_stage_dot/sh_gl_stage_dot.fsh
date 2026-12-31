// The demo's stage: small lights and dust. u_shape 1: round and soft, 0: square
precision highp float;
uniform float u_shape;
varying vec2 v_uv;
varying vec4 v_color;
varying vec3 v_world;
void main()
{
    float a = 1.0;
    if (u_shape > 0.5) { a = max(0.0, 1.0 - 2.0 * length(v_uv - 0.5)); a = a * a * (1.0 + 2.0 * step(0.72, a)); }
    gl_FragColor = vec4(v_color.rgb, v_color.a * min(1.0, a));
}
