// The demo's stage: keeps what shines, and blurs
precision highp float;
uniform vec4 u_step; // a pixel along the blur; from which brightness on, 0 = everything
varying vec2 v_uv;
varying vec4 v_color;
varying vec3 v_world;
void main()
{
    vec3 c = vec3(0.0);
    float all = 0.0;
    for (int i = -6; i <= 6; i++)
    {
        float w = exp(-float(i * i) / 14.0);
        vec3 t = texture2D(gm_BaseTexture, v_uv + u_step.xy * float(i)).rgb;
        if (u_step.z > 0.0) t *= smoothstep(u_step.z, 1.0, max(t.r, max(t.g, t.b)));
        c += t * w;
        all += w;
    }
    gl_FragColor = vec4(c / all, 1.0) * v_color;
}
