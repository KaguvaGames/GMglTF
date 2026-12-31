precision highp float;
uniform vec4 u_rect;
uniform vec4 u_shine;
uniform vec4 u_kind;
varying vec2 v_uv;
varying float v_depth;
void main()
{
    if (u_kind.z < 0.5) if (texture2D(gm_BaseTexture, u_rect.xy + v_uv * u_rect.zw).a < max(u_shine.w, 0.1)) discard;
    vec3 depth = fract(clamp(v_depth, 0.0, 0.9999) * vec3(1.0, 255.0, 65025.0)); // in three bytes
    gl_FragColor = vec4(depth - depth.yzz * vec3(1.0 / 255.0, 1.0 / 255.0, 0.0), 1.0);
}
